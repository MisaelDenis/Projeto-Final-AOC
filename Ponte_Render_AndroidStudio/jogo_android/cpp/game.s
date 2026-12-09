// =============================================================================
// game.s  -  PONTE COM O ANDROID, THREAD DO JOGO E CONTROLES DE TOQUE
// -----------------------------------------------------------------------------
// Existem DUAS threads rodando código nosso:
//
//  1) Thread de interface (UI) do Android: é ela que chama as funções JNI
//     nativeStart / nativeStop / nativeResize / nativeTouch.
//  2) Thread do jogo: criada por nós com pthread_create. Ela roda o laço
//     "lê toques -> atualiza regras 60x por segundo -> desenha".
//
// As duas NÃO podem mexer nas mesmas variáveis ao mesmo tempo. Por isso
// a thread de UI só faz uma coisa: coloca cada toque numa FILA (q_buf).
// Quem tira da fila e interpreta o toque é a thread do jogo.
//
// A fila é um "buffer circular" com um produtor e um consumidor:
//   q_head = quantos eventos já foram COLOCADOS  (só a UI escreve)
//   q_tail = quantos eventos já foram RETIRADOS  (só o jogo escreve)
//   eventos esperando = q_head - q_tail
// Para um lado ver com segurança o que o outro escreveu, usamos:
//   stlr (store-release): "tudo que escrevi antes fica visível antes disto"
//   ldar (load-acquire) : "depois de ler isto, enxergo o que veio antes"
//
// Layout da tela (buffer 800x360, o Android estica para a tela toda):
//   metade esquerda (x < 400)  = joystick de MOVIMENTO
//   metade direita  (x >= 400) = joystick de ATAQUE
//   botões de construção (canto superior direito) têm prioridade
// =============================================================================

.macro EXPORTA nome
    .global \nome
    .hidden \nome
.endm

EXPORTA joyL
EXPORTA joyR
EXPORTA drag_id
EXPORTA drag_type
EXPORTA drag_x
EXPORTA drag_y
EXPORTA drag_tx
EXPORTA drag_ty
EXPORTA pre_tx
EXPORTA pre_ty
EXPORTA over_ticks

// ----------------------------- Constantes ------------------------------------
.equ BUF_W, 800             // resolução do buffer (paisagem, proporção ~20:9)
.equ BUF_H, 360
.equ HALF_X, 400            // divisão entre joystick esquerdo e direito

.equ Q_SIZE, 256            // capacidade da fila (potência de 2)
.equ Q_MASK, 255            // índice = contador AND máscara
.equ EV_SIZE, 16            // cada evento: ação, id, x, y (4 bytes cada)

.equ JOY_R, 50              // raio do joystick em pixels do buffer (igual no render.s)
.equ JOY_DEAD, 6            // zona morta: abaixo disso, ignora
.equ PLAYER_SPEED, 34       // velocidade máxima: 34/256 tile por tick (~8 tiles/s)
.equ PROJ_SPEED, 64         // velocidade do tiro: 64/256 tile por tick (15 tiles/s)
.equ DRAG_OFF, 24           // a construção fica 24 px ACIMA do dedo (para enxergar)
.equ RESTART_DELAY, 60      // após o fim de jogo, espera 1 s antes de aceitar toque
.equ MAX_CATCHUP, 5         // se atrasar, roda no máximo 5 ticks seguidos

.equ BASE_MIN, 7            // iguais ao logic.s (só para a prévia da base)
.equ BASE_MAX, 33

// Ações vindas do Kotlin
.equ ACT_DOWN, 0
.equ ACT_UP, 1
.equ ACT_MOVE, 2
.equ ACT_CANCEL, 3

// Bloco de um joystick (7 valores de 8 bytes). Offsets (iguais no render.s):
.equ J_ID, 0                // id do dedo (-1 = livre)
.equ J_OX, 8                // origem (onde o dedo encostou) = o "zero"
.equ J_OY, 16
.equ J_CX, 24               // posição atual do dedo
.equ J_CY, 32
.equ J_KX, 40               // posição do "pino" desenhado (limitada ao raio)
.equ J_KY, 48

// ------------------------------ Variáveis ------------------------------------
    .section .data
    .balign 8
joyL:       .quad -1, 0, 0, 0, 0, 0, 0
joyR:       .quad -1, 0, 0, 0, 0, 0, 0
drag_id:    .quad -1            // dedo que está arrastando um botão
drag_type:  .quad 0             // 0..2 torres, 3 muro, 4 pá
drag_x:     .quad 0             // posição do dedo
drag_y:     .quad 0
drag_tx:    .quad -1            // tile alvo (-1 = fora do mapa)
drag_ty:    .quad -1
pre_id:     .quad -1            // dedo escolhendo a base (pré-jogo)
pre_tx:     .quad -1            // prévia da base
pre_ty:     .quad -1

    .section .bss
    .balign 8
g_window:    .skip 8            // ANativeWindow*
thread_tid:  .skip 8            // pthread_t
thread_ok:   .skip 8            // 1 = thread criada
game_inited: .skip 8            // 1 = game_init já rodou
over_ticks:  .skip 8            // ticks desde o fim de jogo
running:     .skip 4            // 1 = thread deve continuar
view_wf:     .skip 4            // largura real da tela (float)
view_hf:     .skip 4            // altura real da tela (float)
q_head:      .skip 4
q_tail:      .skip 4
    .balign 16
q_buf:       .skip Q_SIZE*EV_SIZE

    .text
    .balign 4

// =============================================================================
// FUNÇÕES JNI  (chamadas pela thread de UI)
// Nome = Java_ + pacote com "_" + _Classe_ + método
// Sempre: x0 = JNIEnv*, x1 = this. Os argumentos inteiros seguem em x2, x3...
// e os float em s0, s1... (inteiros e floats têm filas SEPARADAS).
// =============================================================================

// void nativeStart(Surface surface)      x2 = surface
    .global Java_com_example_teste0_MainActivity_nativeStart
    .type   Java_com_example_teste0_MainActivity_nativeStart, %function
Java_com_example_teste0_MainActivity_nativeStart:
    stp  x29, x30, [sp, #-16]!
    mov  x29, sp

    mov  x1, x2                         // (env, surface)
    bl   ANativeWindow_fromSurface
    cbz  x0, start_end
    adrp x1, g_window
    str  x0, [x1, :lo12:g_window]

    mov  w1, #BUF_W                     // buffer 800x360 RGBA_8888
    mov  w2, #BUF_H
    mov  w3, #1
    bl   ANativeWindow_setBuffersGeometry

    // game_init só na PRIMEIRA vez. Se o app foi minimizado e voltou,
    // a partida continua de onde parou.
    adrp x0, game_inited
    ldr  x1, [x0, :lo12:game_inited]
    cbnz x1, start_skip_init
    mov  x1, #1
    str  x1, [x0, :lo12:game_inited]
    bl   game_init
start_skip_init:
    bl   input_reset

    // a thread do jogo ainda não existe, então é seguro zerar a fila
    adrp x0, q_head
    str  wzr, [x0, :lo12:q_head]
    adrp x0, q_tail
    str  wzr, [x0, :lo12:q_tail]

    adrp x0, running
    mov  w1, #1
    str  w1, [x0, :lo12:running]

    // pthread_create(&thread_tid, NULL, thread_main, NULL)
    adrp x0, thread_tid
    add  x0, x0, :lo12:thread_tid
    mov  x1, #0
    adrp x2, thread_main                // endereço da função que a thread executa
    add  x2, x2, :lo12:thread_main
    mov  x3, #0
    bl   pthread_create
    cbnz w0, start_fail                 // 0 = sucesso
    adrp x0, thread_ok
    mov  x1, #1
    str  x1, [x0, :lo12:thread_ok]
    b    start_end
start_fail:
    adrp x0, running
    str  wzr, [x0, :lo12:running]
start_end:
    ldp  x29, x30, [sp], #16
    ret

// void nativeStop()
    .global Java_com_example_teste0_MainActivity_nativeStop
    .type   Java_com_example_teste0_MainActivity_nativeStop, %function
Java_com_example_teste0_MainActivity_nativeStop:
    stp  x29, x30, [sp, #-16]!
    mov  x29, sp

    adrp x0, running                    // pede para a thread parar
    add  x0, x0, :lo12:running
    stlr wzr, [x0]

    adrp x0, thread_ok
    ldr  x1, [x0, :lo12:thread_ok]
    cbz  x1, stop_release
    str  xzr, [x0, :lo12:thread_ok]
    adrp x0, thread_tid
    ldr  x0, [x0, :lo12:thread_tid]
    mov  x1, #0
    bl   pthread_join                   // ESPERA a thread terminar de verdade
stop_release:
    // só agora é seguro soltar a janela (a thread não desenha mais)
    adrp x1, g_window
    ldr  x0, [x1, :lo12:g_window]
    cbz  x0, stop_end
    str  xzr, [x1, :lo12:g_window]
    bl   ANativeWindow_release
stop_end:
    ldp  x29, x30, [sp], #16
    ret

// void nativeResize(int width, int height)    w2 = largura, w3 = altura (pixels reais)
    .global Java_com_example_teste0_MainActivity_nativeResize
    .type   Java_com_example_teste0_MainActivity_nativeResize, %function
Java_com_example_teste0_MainActivity_nativeResize:
    scvtf s0, w2                        // scvtf: inteiro com sinal -> float
    scvtf s1, w3
    adrp x0, view_wf
    str  s0, [x0, :lo12:view_wf]
    adrp x0, view_hf
    str  s1, [x0, :lo12:view_hf]
    ret

// void nativeTouch(int id, float x, float y, int action)
//   w2 = id   w3 = action   s0 = x   s1 = y
// Converte da tela real para o buffer 800x360 e põe na fila.
    .global Java_com_example_teste0_MainActivity_nativeTouch
    .type   Java_com_example_teste0_MainActivity_nativeTouch, %function
Java_com_example_teste0_MainActivity_nativeTouch:
    adrp x4, view_wf
    ldr  s2, [x4, :lo12:view_wf]
    adrp x4, view_hf
    ldr  s3, [x4, :lo12:view_hf]
    fcmp s2, #0.0                       // tamanho ainda desconhecido? ignora
    b.le touch_end
    fcmp s3, #0.0
    b.le touch_end

    // bx = x * 800 / largura_real     by = y * 360 / altura_real
    mov  w4, #BUF_W
    scvtf s4, w4
    fmul s0, s0, s4
    fdiv s0, s0, s2
    fcvtzs w5, s0                       // fcvtzs: float -> inteiro (trunca)
    mov  w4, #BUF_H
    scvtf s4, w4
    fmul s1, s1, s4
    fdiv s1, s1, s3
    fcvtzs w6, s1

    // ---- coloca na fila (produtor) ----
    adrp x7, q_head
    add  x7, x7, :lo12:q_head
    ldr  w8, [x7]                       // head: só esta thread escreve
    adrp x9, q_tail
    add  x9, x9, :lo12:q_tail
    ldar w10, [x9]                      // tail: escrito pela thread do jogo
    sub  w11, w8, w10                   // quantos esperando
    cmp  w11, #Q_SIZE
    b.hs touch_end                      // fila cheia: descarta
    and  w11, w8, #Q_MASK               // posição no vetor
    adrp x12, q_buf
    add  x12, x12, :lo12:q_buf
    add  x12, x12, x11, lsl #4          // * 16 bytes
    stp  w3, w2, [x12]                  // ação, id
    stp  w5, w6, [x12, #8]              // x, y no buffer
    add  w8, w8, #1
    stlr w8, [x7]                       // publica o evento
touch_end:
    ret


// =============================================================================
// THREAD DO JOGO
// =============================================================================
    .type thread_main, %function
thread_main:
    stp  x29, x30, [sp, #-48]!
    mov  x29, sp
    stp  x19, x20, [sp, #16]
    stp  x21, x22, [sp, #32]

    // x22 = duração de um tick em nanossegundos = 1e9/60 = 16666667 = 0xFE502B
    // (número grande: montado em 2 partes de 16 bits com movz + movk)
    movz x22, #0x502B
    movk x22, #0x00FE, lsl #16

    bl   now_ns
    mov  x19, x0                        // x19 = horário do próximo tick

thread_loop:
    adrp x0, running
    add  x0, x0, :lo12:running
    ldar w1, [x0]
    cbz  w1, thread_exit

    bl   process_events                 // interpreta os toques acumulados

    bl   now_ns
    mov  x20, x0                        // x20 = agora
    mov  x21, #0                        // ticks rodados nesta volta
tick_loop:
    cmp  x20, x19
    b.lt ticks_done                     // ainda não chegou a hora
    cmp  x21, #MAX_CATCHUP
    b.ge tick_resync
    bl   tick
    add  x19, x19, x22                  // agenda o próximo
    add  x21, x21, #1
    b    tick_loop
tick_resync:
    mov  x19, x20                       // muito atrasado: esquece o atraso
ticks_done:
    cbz  x21, thread_wait               // nada mudou: não precisa redesenhar

    adrp x0, g_window
    ldr  x0, [x0, :lo12:g_window]
    bl   render_frame                   // w0 = 0 ok, 1 = falhou
    cbz  w0, thread_loop
    movz x0, #0x9680                    // falhou: dorme 10 ms (10.000.000 ns)
    movk x0, #0x0098, lsl #16
    bl   sleep_ns
    b    thread_loop

thread_wait:
    sub  x0, x19, x20                   // dorme até o próximo tick
    bl   sleep_ns
    b    thread_loop

thread_exit:
    mov  x0, #0
    ldp  x21, x22, [sp, #32]
    ldp  x19, x20, [sp, #16]
    ldp  x29, x30, [sp], #48
    ret

// ---- x0 = relógio monotônico em nanossegundos ----
    .type now_ns, %function
now_ns:
    stp  x29, x30, [sp, #-32]!
    mov  x29, sp
    mov  w0, #1                         // CLOCK_MONOTONIC
    add  x1, sp, #16                    // struct timespec { seg, nseg } na pilha
    bl   clock_gettime
    ldp  x0, x1, [sp, #16]
    movz x2, #0xCA00                    // 1e9 = 0x3B9ACA00
    movk x2, #0x3B9A, lsl #16
    madd x0, x0, x2, x1                 // seg*1e9 + nseg
    ldp  x29, x30, [sp], #32
    ret

// ---- dorme x0 nanossegundos ----
    .type sleep_ns, %function
sleep_ns:
    stp  x29, x30, [sp, #-32]!
    mov  x29, sp
    movz x2, #0xCA00
    movk x2, #0x3B9A, lsl #16
    udiv x3, x0, x2                     // segundos
    msub x4, x3, x2, x0                 // resto = nanossegundos
    stp  x3, x4, [sp, #16]
    add  x0, sp, #16
    mov  x1, #0
    bl   nanosleep
    ldp  x29, x30, [sp], #32
    ret

// ---- tira todos os eventos da fila (consumidor) ----
    .type process_events, %function
process_events:
    stp  x29, x30, [sp, #-16]!
    mov  x29, sp
pe_loop:
    adrp x9, q_tail
    add  x9, x9, :lo12:q_tail
    ldr  w10, [x9]
    adrp x11, q_head
    add  x11, x11, :lo12:q_head
    ldar w12, [x11]
    cmp  w10, w12
    b.eq pe_end                         // fila vazia
    and  w13, w10, #Q_MASK
    adrp x14, q_buf
    add  x14, x14, :lo12:q_buf
    add  x14, x14, x13, lsl #4
    ldp  w0, w1, [x14]                  // ação, id
    ldpsw x2, x3, [x14, #8]             // x, y (ldpsw estende o sinal p/ 64 bits)
    add  w10, w10, #1
    stlr w10, [x9]                      // libera o espaço para a UI
    bl   handle_event
    b    pe_loop
pe_end:
    ldp  x29, x30, [sp], #16
    ret

// =============================================================================
// handle_event(x0 = ação, x1 = id do dedo, x2 = x, x3 = y)
// =============================================================================
    .type handle_event, %function
handle_event:
    stp  x29, x30, [sp, #-48]!
    mov  x29, sp
    stp  x19, x20, [sp, #16]
    stp  x21, x22, [sp, #32]
    mov  x19, x0                        // ação
    mov  x20, x1                        // id
    mov  x21, x2                        // x
    mov  x22, x3                        // y

    cmp  x19, #ACT_DOWN
    b.eq ev_down
    cmp  x19, #ACT_MOVE
    b.eq ev_move
    cmp  x19, #ACT_UP
    b.eq ev_up
    cmp  x19, #ACT_CANCEL
    b.eq ev_cancel
    b    ev_end

// ---------------- dedo encostou ----------------
ev_down:
    adrp x0, game_over
    ldr  x0, [x0, :lo12:game_over]
    cbz  x0, down_not_over
    // fim de jogo: um toque (depois de 1 s) recomeça
    adrp x0, over_ticks
    ldr  x0, [x0, :lo12:over_ticks]
    cmp  x0, #RESTART_DELAY
    b.lt ev_end
    bl   game_init
    bl   input_reset
    b    ev_end

down_not_over:
    adrp x0, base_status
    ldr  x0, [x0, :lo12:base_status]
    cbnz x0, down_playing
    // ---- pré-jogo: este dedo vai escolher a base ----
    adrp x0, pre_id
    ldr  x1, [x0, :lo12:pre_id]
    cmn  x1, #1                         // cmn = compara com o negativo: x1 == -1 ?
    b.ne ev_end                         // já tem um dedo escolhendo
    str  x20, [x0, :lo12:pre_id]
    mov  x0, x21
    mov  x1, x22
    bl   update_preview
    b    ev_end

down_playing:
    // ---- 1) tocou num botão de construção? ----
    adrp x0, drag_id
    ldr  x1, [x0, :lo12:drag_id]
    cmn  x1, #1
    b.ne down_joys                      // já está arrastando outro
    mov  x0, x21
    mov  x1, x22
    bl   ui_button_at                   // x0 = botão (0..4) ou -1
    tbnz x0, #63, down_joys             // bit 63 ligado = negativo = nenhum
    adrp x1, drag_type
    str  x0, [x1, :lo12:drag_type]
    adrp x1, drag_id
    str  x20, [x1, :lo12:drag_id]
    mov  x0, x21
    mov  x1, x22
    bl   update_drag
    b    ev_end

down_joys:
    // ---- 2) joystick: metade esquerda ou direita ----
    cmp  x21, #HALF_X
    b.ge down_right
    adrp x0, joyL
    add  x0, x0, :lo12:joyL
    b    down_joy
down_right:
    adrp x0, joyR
    add  x0, x0, :lo12:joyR
down_joy:
    ldr  x1, [x0, #J_ID]
    cmn  x1, #1
    b.ne ev_end                         // esse lado já tem um dedo
    str  x20, [x0, #J_ID]
    stp  x21, x22, [x0, #J_OX]          // este ponto vira o "zero"
    stp  x21, x22, [x0, #J_CX]
    stp  x21, x22, [x0, #J_KX]
    b    ev_end

// ---------------- dedo arrastou ----------------
ev_move:
    adrp x0, pre_id
    ldr  x1, [x0, :lo12:pre_id]
    cmp  x1, x20
    b.ne move_drag
    mov  x0, x21
    mov  x1, x22
    bl   update_preview
move_drag:
    adrp x0, drag_id
    ldr  x1, [x0, :lo12:drag_id]
    cmp  x1, x20
    b.ne move_joyL
    mov  x0, x21
    mov  x1, x22
    bl   update_drag
move_joyL:
    adrp x0, joyL
    add  x0, x0, :lo12:joyL
    ldr  x1, [x0, #J_ID]
    cmp  x1, x20
    b.ne move_joyR
    stp  x21, x22, [x0, #J_CX]
move_joyR:
    adrp x0, joyR
    add  x0, x0, :lo12:joyR
    ldr  x1, [x0, #J_ID]
    cmp  x1, x20
    b.ne ev_end
    stp  x21, x22, [x0, #J_CX]
    b    ev_end

// ---------------- dedo soltou ----------------
ev_up:
    // pré-jogo: soltar o dedo fixa a base
    adrp x0, pre_id
    ldr  x1, [x0, :lo12:pre_id]
    cmp  x1, x20
    b.ne up_drag
    mov  x1, #-1
    str  x1, [x0, :lo12:pre_id]
    mov  x0, x21
    mov  x1, x22
    bl   update_preview
    adrp x0, pre_tx
    ldr  x0, [x0, :lo12:pre_tx]
    tbnz x0, #63, up_drag               // soltou fora do mapa: não faz nada
    adrp x1, pre_ty
    ldr  x1, [x1, :lo12:pre_ty]
    bl   game_place_base
    mov  x0, #-1
    adrp x1, pre_tx
    str  x0, [x1, :lo12:pre_tx]
    adrp x1, pre_ty
    str  x0, [x1, :lo12:pre_ty]

up_drag:
    // soltou uma construção (ou a pá) sobre o mapa
    adrp x0, drag_id
    ldr  x1, [x0, :lo12:drag_id]
    cmp  x1, x20
    b.ne up_joys
    mov  x1, #-1
    str  x1, [x0, :lo12:drag_id]
    mov  x0, x21
    mov  x1, x22
    bl   update_drag                    // tile final
    adrp x1, drag_tx
    ldr  x1, [x1, :lo12:drag_tx]
    tbnz x1, #63, up_joys               // fora do mapa: cancela
    adrp x2, drag_ty
    ldr  x2, [x2, :lo12:drag_ty]
    adrp x0, drag_type
    ldr  x0, [x0, :lo12:drag_type]
    cmp  x0, #4
    b.eq up_sell
    bl   game_build                     // (tipo, tx, ty)
    b    up_joys
up_sell:
    mov  x0, x1
    mov  x1, x2
    bl   game_sell                      // (tx, ty)

up_joys:
    bl   release_joys                   // usa x20 (id), que é preservado
    b    ev_end

// ---------------- toque cancelado pelo sistema ----------------
// Solta tudo deste dedo SEM construir nada.
ev_cancel:
    mov  x1, #-1
    adrp x0, pre_id
    ldr  x2, [x0, :lo12:pre_id]
    cmp  x2, x20
    b.ne cancel_drag
    str  x1, [x0, :lo12:pre_id]
    adrp x0, pre_tx
    str  x1, [x0, :lo12:pre_tx]
    adrp x0, pre_ty
    str  x1, [x0, :lo12:pre_ty]
cancel_drag:
    adrp x0, drag_id
    ldr  x2, [x0, :lo12:drag_id]
    cmp  x2, x20
    b.ne cancel_joys
    str  x1, [x0, :lo12:drag_id]
cancel_joys:
    bl   release_joys

ev_end:
    ldp  x21, x22, [sp, #32]
    ldp  x19, x20, [sp, #16]
    ldp  x29, x30, [sp], #48
    ret

// release_joys: libera o joystick que pertence ao dedo x20.
// (Função interna de handle_event: lê x20 de propósito.)
    .type release_joys, %function
release_joys:
    mov  x1, #-1
    adrp x0, joyL
    add  x0, x0, :lo12:joyL
    ldr  x2, [x0, #J_ID]
    cmp  x2, x20
    b.ne 1f
    str  x1, [x0, #J_ID]
1:  adrp x0, joyR
    add  x0, x0, :lo12:joyR
    ldr  x2, [x0, #J_ID]
    cmp  x2, x20
    b.ne 2f
    str  x1, [x0, #J_ID]
2:  ret

// update_preview(x0 = x, x1 = y): calcula o tile da prévia da base
    .type update_preview, %function
update_preview:
    stp  x29, x30, [sp, #-16]!
    mov  x29, sp
    bl   ui_tile_at                     // x0, x1 = tile (ou -1, -1)
    tbnz x0, #63, preview_store
    mov  x2, #BASE_MIN                  // mesma faixa que o logic.s aceita
    cmp  x0, x2
    csel x0, x2, x0, lt
    cmp  x1, x2
    csel x1, x2, x1, lt
    mov  x2, #BASE_MAX
    cmp  x0, x2
    csel x0, x2, x0, gt
    cmp  x1, x2
    csel x1, x2, x1, gt
preview_store:
    adrp x2, pre_tx
    str  x0, [x2, :lo12:pre_tx]
    adrp x2, pre_ty
    str  x1, [x2, :lo12:pre_ty]
    ldp  x29, x30, [sp], #16
    ret

// update_drag(x0 = x, x1 = y): guarda a posição do dedo e o tile alvo
    .type update_drag, %function
update_drag:
    stp  x29, x30, [sp, #-16]!
    mov  x29, sp
    adrp x2, drag_x
    str  x0, [x2, :lo12:drag_x]
    adrp x2, drag_y
    str  x1, [x2, :lo12:drag_y]
    sub  x1, x1, #DRAG_OFF              // alvo um pouco acima do dedo
    bl   ui_tile_at
    adrp x2, drag_tx
    str  x0, [x2, :lo12:drag_tx]
    adrp x2, drag_ty
    str  x1, [x2, :lo12:drag_ty]
    ldp  x29, x30, [sp], #16
    ret

// input_reset: solta todos os dedos
    .type input_reset, %function
input_reset:
    mov  x1, #-1
    adrp x0, joyL
    add  x0, x0, :lo12:joyL
    str  x1, [x0, #J_ID]
    adrp x0, joyR
    add  x0, x0, :lo12:joyR
    str  x1, [x0, #J_ID]
    adrp x0, drag_id
    str  x1, [x0, :lo12:drag_id]
    adrp x0, pre_id
    str  x1, [x0, :lo12:pre_id]
    adrp x0, pre_tx
    str  x1, [x0, :lo12:pre_tx]
    adrp x0, pre_ty
    str  x1, [x0, :lo12:pre_ty]
    ret

// =============================================================================
// tick: um passo de 1/60 s
// =============================================================================
    .type tick, %function
tick:
    stp  x29, x30, [sp, #-16]!
    mov  x29, sp

    adrp x0, game_over
    ldr  x0, [x0, :lo12:game_over]
    cbz  x0, tick_alive
    adrp x0, over_ticks                 // conta o tempo na tela de fim
    ldr  x1, [x0, :lo12:over_ticks]
    add  x1, x1, #1
    str  x1, [x0, :lo12:over_ticks]
    b    tick_end
tick_alive:
    adrp x0, over_ticks
    str  xzr, [x0, :lo12:over_ticks]
    adrp x0, base_status
    ldr  x0, [x0, :lo12:base_status]
    cbz  x0, tick_end                   // pré-jogo: nada se move

    // ---- joystick esquerdo: andar ----
    adrp x0, joyL
    add  x0, x0, :lo12:joyL
    bl   joy_compute                    // w0=ativo, s0/s1=direção, s2=força
    cbz  w0, tick_fire
    mov  w1, #PLAYER_SPEED
    scvtf s3, w1
    fmul s2, s2, s3                     // velocidade = força * máximo
    fmul s0, s0, s2
    fmul s1, s1, s2
    fcvtzs x0, s0
    fcvtzs x1, s1
    bl   game_move_player

tick_fire:
    // ---- joystick direito: atirar na direção ----
    adrp x0, joyR
    add  x0, x0, :lo12:joyR
    bl   joy_compute
    cbz  w0, tick_update
    mov  w1, #PROJ_SPEED
    scvtf s3, w1
    fmul s0, s0, s3
    fmul s1, s1, s3
    fcvtzs x0, s0
    fcvtzs x1, s1
    bl   game_fire

tick_update:
    bl   game_update
tick_end:
    ldp  x29, x30, [sp], #16
    ret

// =============================================================================
// joy_compute(x0 = bloco do joystick)
// Retorna: w0 = 1 se o dedo saiu da zona morta (senão 0)
//          s0, s1 = direção com comprimento 1 (dx/dist, dy/dist)
//          s2     = força de 0 a 1 (dist/raio, limitada a 1)
// Também atualiza o "pino" (J_KX, J_KY) para o desenho.
// Usa só s16-s22: no ARM64, d8-d15 devem ser preservados por quem é chamado,
// e v16-v31 são livres. Assim não precisamos salvar nada.
// =============================================================================
    .type joy_compute, %function
joy_compute:
    ldr  x1, [x0, #J_ID]
    cmn  x1, #1
    b.eq joy_off
    ldp  x2, x3, [x0, #J_OX]            // origem
    ldp  x4, x5, [x0, #J_CX]            // dedo
    sub  x4, x4, x2                     // dx
    sub  x5, x5, x3                     // dy
    scvtf s16, x4
    scvtf s17, x5
    fmul  s18, s16, s16
    fmadd s18, s17, s17, s18            // fmadd: s18 = s17*s17 + s18
    fsqrt s18, s18                      // dist = raiz(dx² + dy²)
    mov  w6, #JOY_R
    scvtf s19, w6                       // raio

    // pino: se passou do raio, prende na borda do círculo
    fcmp s18, s19
    b.le joy_inside
    fdiv s20, s19, s18                  // raio / dist
    fmul s21, s16, s20
    fmul s22, s17, s20
    fcvtzs x6, s21
    fcvtzs x7, s22
    add  x6, x2, x6
    add  x7, x3, x7
    stp  x6, x7, [x0, #J_KX]
    b    joy_knob_done
joy_inside:
    ldp  x6, x7, [x0, #J_CX]
    stp  x6, x7, [x0, #J_KX]
joy_knob_done:

    mov  w6, #JOY_DEAD
    scvtf s20, w6
    fcmp s18, s20
    b.lt joy_off                        // muito perto do centro

    fdiv s0, s16, s18                   // direção normalizada
    fdiv s1, s17, s18
    fmin s2, s18, s19                   // força = min(dist, raio) / raio
    fdiv s2, s2, s19
    mov  w0, #1
    ret
joy_off:
    mov  w0, #0
    ret

    .section .note.GNU-stack,"",%progbits
