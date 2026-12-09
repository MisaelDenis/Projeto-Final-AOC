// =============================================================================
// render.s  -  DESENHO POR SOFTWARE (pixel a pixel)
// -----------------------------------------------------------------------------
// Tudo é desenhado num buffer 800x360 RGBA_8888 obtido com ANativeWindow_lock.
// Cada pixel é uma palavra de 32 bits no formato 0xAABBGGRR (na memória os
// bytes ficam R, G, B, A). Ex.: vermelho puro = 0xFF0000FF.
//
// Organização da tela (paisagem):
//   x 0..229     painel esquerdo: placar (HUD)
//   x 230..570   mapa VISÍVEL: só a área do jogador (tiles 5 a 35 = 31x31),
//                tiles de 11x11 pixels (341x341), y 16..356
//   x 571..799   painel direito: botões de construção
//
// "Câmera": o mundo continua tendo 41x41 tiles (0 a 40), mas só desenhamos
// do tile VIEW_MIN (5) em diante. As bordas, onde os inimigos nascem, ficam
// fora da tela. A conversão tile -> pixel é:
//     pixel = MAP_X0 + (tile - VIEW_MIN) * TILE
// Tudo que for desenhado fora da janela do mapa é cortado (clipping).
//
// Funções usadas por outros arquivos:
//   render_frame(x0 = ANativeWindow*) -> w0 = 0 ok / 1 falhou
//   ui_tile_at(x0 = x, x1 = y)        -> x0, x1 = tile (ou -1, -1)
//   ui_button_at(x0 = x, x1 = y)      -> x0 = botão 0..4 (ou -1)
// =============================================================================

.macro EXPORTA nome
    .global \nome
    .hidden \nome
.endm

EXPORTA render_frame
EXPORTA ui_tile_at
EXPORTA ui_button_at

// COR registrador, 0xAABBGGRR : monta uma cor de 32 bits em 2 instruções.
// movz escreve 16 bits (e zera o resto); movk escreve outros 16 sem apagar.
.macro COR reg, valor
    movz \reg, #((\valor) & 0xFFFF)
    movk \reg, #(((\valor) >> 16) & 0xFFFF), lsl #16
.endm

// TILE_PX destino, tile, base: pixel do canto do tile = base + (tile-5)*11
// (usa x16 como rascunho)
.macro TILE_PX rd, rt, base
    sub  \rd, \rt, #VIEW_MIN
    mov  x16, #TILE
    mul  \rd, \rd, x16
    add  \rd, \rd, #(\base)
.endm

// FP_PX destino, posição, base: ponto fixo (1 tile = 256) -> pixel
//   pixel = base + ((pos - 5*256) * 11) / 256      ("asr #8" = dividir por 256)
.macro FP_PX rd, rf, base
    sub  \rd, \rf, #(VIEW_MIN*256)
    mov  x16, #TILE
    mul  \rd, \rd, x16
    asr  \rd, \rd, #8
    add  \rd, \rd, #(\base)
.endm

// ------------------------------- Layout --------------------------------------
.equ BUF_W, 800
.equ BUF_H, 360
.equ TILE, 11                       // pixels por tile (era 8)
.equ VIEW_MIN, 5                    // = INF_PLAYER_LIM do logic.s
.equ VIEW_TILES, 31                 // tiles 5..35 (SUP_PLAYER_LIM - INF_PLAYER_LIM + 1)
.equ MAP_PX, VIEW_TILES*TILE        // 341
.equ MAP_X0, 230                    // (800 - 341) / 2
.equ MAP_Y0, 16

.equ BTN_COUNT, 5
.equ BTN_X0, 574
.equ BTN_Y0, 8
.equ BTN_W, 42
.equ BTN_H, 42
.equ BTN_STEP, 46
.equ BTN_HIT_H, 58                  // área de toque inclui o preço embaixo

.equ BAR_W, 150
.equ BAR_H, 8
.equ KNOB_R, 14

// Valores que precisam ser IGUAIS aos de outros arquivos
.equ JOY_R, 50                      // game.s
.equ DRAG_OFF, 24                   // game.s
.equ RESTART_DELAY, 60              // game.s
.equ DAY_TIME, 4000                 // logic.s
.equ NIGHT_TIME, 3000               // logic.s
.equ BASE_MIN, 7                    // logic.s
.equ BASE_MAX, 33                   // logic.s
.equ J_ID, 0                        // game.s (bloco do joystick)
.equ J_OX, 8
.equ J_OY, 16
.equ J_KX, 40
.equ J_KY, 48

// ------------------------------- Cores ---------------------------------------
.equ COL_PANEL,    0xFF1C1412       // fundo dos painéis
.equ COL_DAY_A,    0xFF3C8C4C       // grama (xadrez)
.equ COL_DAY_B,    0xFF388246
.equ COL_NIGHT_A,  0xFF443A22
.equ COL_NIGHT_B,  0xFF3E341E
.equ COL_LIMIT,    0xFF5A7A5A       // contorno da área do jogador
.equ COL_DARK,     0xFF141414
.equ COL_WHITE,    0xFFFFFFFF
.equ COL_GRAY,     0xFFB4AAAA
.equ COL_DIM,      0xFF6E6464
.equ COL_YELLOW,   0xFF32D2FA
.equ COL_ORANGE,   0xFF2896F0
.equ COL_RED,      0xFF3C3CE6
.equ COL_BROWN,    0xFF145078
.equ COL_BAR_BG,   0xFF3C3C3C
.equ COL_DAYBAR,   0xFF3CC8FF
.equ COL_NIGHTBAR, 0xFFE66E5A
.equ COL_BTN_ON,   0xFF8C7878
.equ COL_BTN_OFF,  0xFF3A3434
.equ COL_BTN_BG,   0xFF2A2222
.equ COL_PROJ,     0xFF5AF0FF
.equ COL_RING,     0xFFC8C8C8
.equ COL_KNOB_L,   0xFFF0F0F0
.equ COL_KNOB_R,   0xFF5A78FF

// ------------------------------- Dados ---------------------------------------
    .section .rodata
    .balign 2
// Fonte 3x5: cada caractere cabe em 15 bits. Lendo da esquerda para a
// direita e de cima para baixo, o bit 14 é o pixel do canto superior
// esquerdo e o bit 0 o do canto inferior direito.
font3x5:
    .hword 0x7B6F   // 0  111 101 101 101 111
    .hword 0x2C97   // 1  010 110 010 010 111
    .hword 0x73E7   // 2  111 001 111 100 111
    .hword 0x73CF   // 3  111 001 111 001 111
    .hword 0x5BC9   // 4  101 101 111 001 001
    .hword 0x79CF   // 5  111 100 111 001 111
    .hword 0x79EF   // 6  111 100 111 101 111
    .hword 0x7249   // 7  111 001 001 001 001
    .hword 0x7BEF   // 8  111 101 111 101 111
    .hword 0x7BCF   // 9  111 101 111 001 111
    .hword 0x2BED   // A  010 101 111 101 101
    .hword 0x6BAE   // B  110 101 110 101 110
    .hword 0x3923   // C  011 100 100 100 011
    .hword 0x6B6E   // D  110 101 101 101 110
    .hword 0x79A7   // E  111 100 110 100 111
    .hword 0x79A4   // F  111 100 110 100 100
    .hword 0x396B   // G  011 100 101 101 011
    .hword 0x5BED   // H  101 101 111 101 101
    .hword 0x7497   // I  111 010 010 010 111
    .hword 0x126A   // J  001 001 001 101 010
    .hword 0x5BAD   // K  101 101 110 101 101
    .hword 0x4927   // L  100 100 100 100 111
    .hword 0x5FED   // M  101 111 111 101 101
    .hword 0x6B6D   // N  110 101 101 101 101
    .hword 0x2B6A   // O  010 101 101 101 010
    .hword 0x6BA4   // P  110 101 110 100 100
    .hword 0x2B7B   // Q  010 101 101 111 011
    .hword 0x6BAD   // R  110 101 110 101 101
    .hword 0x388E   // S  011 100 010 001 110
    .hword 0x7492   // T  111 010 010 010 010
    .hword 0x5B6F   // U  101 101 101 101 111
    .hword 0x5B6A   // V  101 101 101 101 010
    .hword 0x5BFD   // W  101 101 111 111 101
    .hword 0x5AAD   // X  101 101 010 101 101
    .hword 0x5A92   // Y  101 101 010 010 010
    .hword 0x72A7   // Z  111 001 010 100 111

    .balign 4
// Ícones desenhados com retângulos (até 4 por ícone, 8 bytes cada):
//   x, y (canto, relativo ao centro), largura, altura  -> em "unidades"
//   cor (.word)
// Na escala 1 uma unidade = 1 pixel (ícone 8x8 = 1 tile); na escala 3 = 3 px.
icon_rects:
    // 0: torre 1 (azul)
    .byte -4, -4, 8, 8
    .word COL_DARK
    .byte -3, -3, 6, 6
    .word 0xFFE6783C
    .byte -1, -1, 2, 2
    .word COL_DARK
    .byte 0, 0, 0, 0
    .word 0
    // 1: torre 2 (roxa)
    .byte -4, -4, 8, 8
    .word COL_DARK
    .byte -3, -3, 6, 6
    .word 0xFFDC50AA
    .byte -1, -1, 2, 2
    .word COL_DARK
    .byte 0, 0, 0, 0
    .word 0
    // 2: torre 3 (laranja)
    .byte -4, -4, 8, 8
    .word COL_DARK
    .byte -3, -3, 6, 6
    .word COL_ORANGE
    .byte -1, -1, 2, 2
    .word COL_DARK
    .byte 0, 0, 0, 0
    .word 0
    // 3: muro (cinza)
    .byte -4, -4, 8, 8
    .word 0xFF968C8C
    .byte -2, -2, 4, 4
    .word 0xFF6E6464
    .byte 0, 0, 0, 0
    .word 0
    .byte 0, 0, 0, 0
    .word 0
    // 4: pá (cabo marrom, lâmina cinza)
    .byte -1, -4, 2, 5
    .word COL_BROWN
    .byte -2, -4, 4, 1
    .word COL_BROWN
    .byte -3, 1, 6, 3
    .word 0xFFC8C8C8
    .byte -2, 4, 4, 1
    .word 0xFFC8C8C8
icon_count:
    .byte 3, 3, 3, 2, 4

    .balign 8
// Aparência dos inimigos, na ordem da enemy_table (zumbi, voador,
// perseguidor, tanque). "inset" = quantos pixels encolher dentro do tile.
enemy_inset:
    .quad 2, 3, 2, 1
enemy_color:
    .word 0xFF78F0D2, 0xFFFFE650, 0xFF4646FF, 0xFF3C5A78

str_pontos:    .asciz "PONTOS"
str_vida:      .asciz "VIDA"
str_base:      .asciz "BASE"
str_abates:    .asciz "ABATES"
str_dia:       .asciz "DIA"
str_noite:     .asciz "NOITE"
str_mover:     .asciz "MOVER"
str_atirar:    .asciz "ATIRAR"
str_pre:       .asciz "TOQUE NO MAPA PARA POSICIONAR A BASE"
str_fim:       .asciz "FIM DE JOGO"
str_recomecar: .asciz "TOQUE PARA RECOMECAR"

// Endereços das variáveis de cada torre (usado pelos botões).
// Fica em .data porque contém endereços.
    .section .data
    .balign 8
btn_info:
    .quad tower1_unlock, tower1_price, tower1_unlock_price
    .quad tower2_unlock, tower2_price, tower2_unlock_price
    .quad tower3_unlock, tower3_price, tower3_unlock_price

    .section .bss
    .balign 8
fb_bits:     .skip 8                // endereço do 1º pixel
fb_stride:   .skip 8                // pixels por linha na memória (>= largura)
fb_w:        .skip 8
fb_h:        .skip 8
frame_count: .skip 8                // usado para piscar coisas
clip_x0:     .skip 8                // janela de recorte: só pinta dentro de
clip_y0:     .skip 8                //   clip_x0 <= x < clip_x1
clip_x1:     .skip 8                //   clip_y0 <= y < clip_y1
clip_y1:     .skip 8

    .text
    .balign 4

// =============================================================================
// render_frame(x0 = ANativeWindow*)  ->  w0 = 0 (ok) ou 1 (falhou)
// =============================================================================
    .type render_frame, %function
render_frame:
    stp  x29, x30, [sp, #-80]!
    mov  x29, sp
    stp  x19, x20, [sp, #16]
    // sp+32 .. sp+79: struct ANativeWindow_Buffer (48 bytes)
    //   +0 width  +4 height  +8 stride  +12 format  +16 bits
    mov  x19, x0
    cbz  x19, rf_fail
    mov  x0, x19
    add  x1, sp, #32
    mov  x2, #0
    bl   ANativeWindow_lock
    cbnz w0, rf_fail

    ldr  w1, [sp, #32]
    ldr  w2, [sp, #36]
    ldr  w3, [sp, #40]
    ldr  x4, [sp, #48]
    adrp x5, fb_w
    str  x1, [x5, :lo12:fb_w]
    adrp x5, fb_h
    str  x2, [x5, :lo12:fb_h]
    adrp x5, fb_stride
    str  x3, [x5, :lo12:fb_stride]
    adrp x5, fb_bits
    str  x4, [x5, :lo12:fb_bits]

    bl   set_clip_full
    bl   draw_scene

    // depois do unlock o buffer não é mais nosso: recorte vazio garante
    // que nada seja desenhado fora do lock
    adrp x5, clip_x1
    str  xzr, [x5, :lo12:clip_x1]
    adrp x5, clip_y1
    str  xzr, [x5, :lo12:clip_y1]

    mov  x0, x19
    bl   ANativeWindow_unlockAndPost
    mov  w0, #0
    b    rf_end
rf_fail:
    mov  w0, #1
rf_end:
    ldp  x19, x20, [sp, #16]
    ldp  x29, x30, [sp], #80
    ret

// =============================================================================
// ui_tile_at(x0 = x, x1 = y) -> x0 = tile x, x1 = tile y   (ou -1, -1)
// =============================================================================
    .type ui_tile_at, %function
ui_tile_at:
    sub  x0, x0, #MAP_X0
    sub  x1, x1, #MAP_Y0
    cmp  x0, #MAP_PX                    // sem sinal: negativo também falha
    b.hs uta_out
    cmp  x1, #MAP_PX
    b.hs uta_out
    mov  x2, #TILE                      // tile = pixel / 11 + 5
    udiv x0, x0, x2
    udiv x1, x1, x2
    add  x0, x0, #VIEW_MIN
    add  x1, x1, #VIEW_MIN
    ret
uta_out:
    mov  x0, #-1
    mov  x1, #-1
    ret

// =============================================================================
// ui_button_at(x0 = x, x1 = y) -> x0 = botão 0..4 (ou -1)
// =============================================================================
    .type ui_button_at, %function
ui_button_at:
    sub  x1, x1, #BTN_Y0
    cmp  x1, #BTN_HIT_H
    b.hs uba_none
    sub  x0, x0, #BTN_X0
    cmp  x0, #(BTN_STEP*BTN_COUNT)
    b.hs uba_none
    mov  x2, #BTN_STEP
    udiv x3, x0, x2                     // qual botão
    msub x4, x3, x2, x0                 // posição dentro dele
    cmp  x4, #BTN_W
    b.hs uba_none                       // caiu no espaço entre botões
    mov  x0, x3
    ret
uba_none:
    mov  x0, #-1
    ret

// =============================================================================
// PRIMITIVAS
// =============================================================================

// fill_rect(x0 = x, x1 = y, x2 = largura, x3 = altura, w4 = cor)
// Recorta (clipping) pela janela clip_*, então pode receber valores fora.
// Usa NEON: "dup v0.4s, w4" copia a cor nas 4 faixas de 32 bits de v0, e
// "stp q0, q0" grava 32 bytes = 8 pixels por instrução.
    .type fill_rect, %function
fill_rect:
    add  x5, x0, x2                     // x final (exclusivo)
    add  x6, x1, x3                     // y final
    adrp x7, clip_x0                    // corta pela janela de recorte
    ldr  x7, [x7, :lo12:clip_x0]
    cmp  x0, x7
    csel x0, x7, x0, lt
    adrp x7, clip_y0
    ldr  x7, [x7, :lo12:clip_y0]
    cmp  x1, x7
    csel x1, x7, x1, lt
    adrp x7, clip_x1
    ldr  x7, [x7, :lo12:clip_x1]
    cmp  x5, x7
    csel x5, x7, x5, gt
    adrp x8, clip_y1
    ldr  x8, [x8, :lo12:clip_y1]
    cmp  x6, x8
    csel x6, x8, x6, gt
    cmp  x0, x5
    b.ge fr_end                         // nada para pintar
    cmp  x1, x6
    b.ge fr_end

    adrp x9, fb_bits
    ldr  x9, [x9, :lo12:fb_bits]
    adrp x10, fb_stride
    ldr  x10, [x10, :lo12:fb_stride]
    dup  v0.4s, w4
    madd x11, x1, x10, x0               // índice = y*stride + x
    add  x11, x9, x11, lsl #2           // endereço = bits + índice*4
    sub  x13, x5, x0                    // largura recortada
fr_row:
    mov  x12, x11
    mov  x14, x13
fr_8:
    cmp  x14, #8
    b.lt fr_1
    stp  q0, q0, [x12], #32             // 8 pixels de uma vez
    sub  x14, x14, #8
    b    fr_8
fr_1:
    cbz  x14, fr_next
    str  w4, [x12], #4                  // o que sobrou, 1 por vez
    sub  x14, x14, #1
    b    fr_1
fr_next:
    add  x11, x11, x10, lsl #2          // próxima linha
    add  x1, x1, #1
    cmp  x1, x6
    b.lt fr_row
fr_end:
    ret

// draw_circle(x0 = cx, x1 = cy, x2 = raio, x3 = raio interno, w4 = cor)
// Pinta os pixels com  raio_interno² <= dx² + dy² <= raio².
// raio interno 0 = círculo cheio; raio-2 = anel de 2 px.
    .type draw_circle, %function
draw_circle:
    mul  x5, x2, x2
    mul  x6, x3, x3
    adrp x7, clip_x1
    ldr  x7, [x7, :lo12:clip_x1]
    adrp x8, clip_y1
    ldr  x8, [x8, :lo12:clip_y1]
    adrp x9, fb_bits
    ldr  x9, [x9, :lo12:fb_bits]
    adrp x10, fb_stride
    ldr  x10, [x10, :lo12:fb_stride]
    adrp x17, clip_x0
    ldr  x17, [x17, :lo12:clip_x0]
    adrp x3, clip_y0                    // x3 (raio interno) já virou x6
    ldr  x3, [x3, :lo12:clip_y0]
    neg  x11, x2                        // dy = -raio
dc_row:
    cmp  x11, x2
    b.gt dc_end
    add  x15, x1, x11                   // py
    cmp  x15, x3
    b.lt dc_next_row                    // acima da janela
    cmp  x15, x8
    b.ge dc_next_row                    // abaixo da janela
    neg  x12, x2                        // dx = -raio
dc_col:
    cmp  x12, x2
    b.gt dc_next_row
    mul  x13, x12, x12
    madd x13, x11, x11, x13             // dx² + dy²
    cmp  x13, x5
    b.gt dc_next_col
    cmp  x13, x6
    b.lt dc_next_col
    add  x14, x0, x12                   // px
    cmp  x14, x17
    b.lt dc_next_col
    cmp  x14, x7
    b.ge dc_next_col
    madd x16, x15, x10, x14
    str  w4, [x9, x16, lsl #2]
dc_next_col:
    add  x12, x12, #1
    b    dc_col
dc_next_row:
    add  x11, x11, #1
    b    dc_row
dc_end:
    ret

// set_clip_full: pode pintar a tela toda
    .type set_clip_full, %function
set_clip_full:
    adrp x0, clip_x0
    str  xzr, [x0, :lo12:clip_x0]
    adrp x0, clip_y0
    str  xzr, [x0, :lo12:clip_y0]
    adrp x0, fb_w
    ldr  x1, [x0, :lo12:fb_w]
    adrp x0, clip_x1
    str  x1, [x0, :lo12:clip_x1]
    adrp x0, fb_h
    ldr  x1, [x0, :lo12:fb_h]
    adrp x0, clip_y1
    str  x1, [x0, :lo12:clip_y1]
    ret

// set_clip_map: só pode pintar dentro do mapa visível
// (quem estiver nas bordas do mundo fica escondido)
    .type set_clip_map, %function
set_clip_map:
    adrp x0, clip_x0
    mov  x1, #MAP_X0
    str  x1, [x0, :lo12:clip_x0]
    adrp x0, clip_y0
    mov  x1, #MAP_Y0
    str  x1, [x0, :lo12:clip_y0]
    adrp x0, clip_x1
    mov  x1, #(MAP_X0+MAP_PX)
    str  x1, [x0, :lo12:clip_x1]
    adrp x0, clip_y1
    mov  x1, #(MAP_Y0+MAP_PX)
    str  x1, [x0, :lo12:clip_y1]
    ret

// draw_outline(x0 = x, x1 = y, x2 = largura, x3 = altura, w4 = cor): borda de 1 px
    .type draw_outline, %function
draw_outline:
    stp  x29, x30, [sp, #-64]!
    mov  x29, sp
    stp  x19, x20, [sp, #16]
    stp  x21, x22, [sp, #32]
    str  x23, [sp, #48]
    mov  x19, x0
    mov  x20, x1
    mov  x21, x2
    mov  x22, x3
    mov  w23, w4
    mov  x3, #1                         // cima
    bl   fill_rect
    mov  x0, x19                        // baixo
    add  x1, x20, x22
    sub  x1, x1, #1
    mov  x2, x21
    mov  x3, #1
    mov  w4, w23
    bl   fill_rect
    mov  x0, x19                        // esquerda
    mov  x1, x20
    mov  x2, #1
    mov  x3, x22
    mov  w4, w23
    bl   fill_rect
    add  x0, x19, x21                   // direita
    sub  x0, x0, #1
    mov  x1, x20
    mov  x2, #1
    mov  x3, x22
    mov  w4, w23
    bl   fill_rect
    ldr  x23, [sp, #48]
    ldp  x21, x22, [sp, #32]
    ldp  x19, x20, [sp, #16]
    ldp  x29, x30, [sp], #64
    ret

// draw_tile_rect(x0 = tile x, x1 = tile y, x2 = recuo, w3 = cor)
// Quadrado dentro do tile, recuado "recuo" pixels de cada lado.
// Recuo negativo = maior que o tile (usado na base).
    .type draw_tile_rect, %function
draw_tile_rect:
    mov  w4, w3
    TILE_PX x0, x0, MAP_X0
    add  x0, x0, x2
    TILE_PX x1, x1, MAP_Y0
    add  x1, x1, x2
    mov  x5, #TILE
    sub  x5, x5, x2, lsl #1             // lado = TILE - 2*recuo
    mov  x2, x5
    mov  x3, x5
    b    fill_rect                      // "tail call": fill_rect volta direto p/ quem nos chamou

// draw_icon(x0 = ícone, x1 = centro x, x2 = centro y, x3 = escala)
    .type draw_icon, %function
draw_icon:
    stp  x29, x30, [sp, #-64]!
    mov  x29, sp
    stp  x19, x20, [sp, #16]
    stp  x21, x22, [sp, #32]
    str  x23, [sp, #48]
    mov  x19, x1
    mov  x20, x2
    mov  x21, x3
    adrp x5, icon_count
    add  x5, x5, :lo12:icon_count
    ldrb w22, [x5, x0]                  // quantos retângulos
    adrp x23, icon_rects
    add  x23, x23, :lo12:icon_rects
    add  x23, x23, x0, lsl #5           // 32 bytes por ícone
di_loop:
    cbz  x22, di_end
    ldrsb x0, [x23]                     // ldrsb: lê 1 byte COM sinal (-4 continua -4)
    ldrsb x1, [x23, #1]
    ldrb w2, [x23, #2]
    ldrb w3, [x23, #3]
    ldr  w4, [x23, #4]
    madd x0, x0, x21, x19               // centro + x*escala
    madd x1, x1, x21, x20
    mul  x2, x2, x21
    mul  x3, x3, x21
    bl   fill_rect
    add  x23, x23, #8
    sub  x22, x22, #1
    b    di_loop
di_end:
    ldr  x23, [sp, #48]
    ldp  x21, x22, [sp, #32]
    ldp  x19, x20, [sp, #16]
    ldp  x29, x30, [sp], #64
    ret

// draw_char(x0 = x, x1 = y, w2 = caractere ASCII, x3 = escala, w4 = cor)
    .type draw_char, %function
draw_char:
    stp  x29, x30, [sp, #-64]!
    mov  x29, sp
    stp  x19, x20, [sp, #16]
    stp  x21, x22, [sp, #32]
    stp  x23, x24, [sp, #48]
    mov  x19, x0
    mov  x20, x1
    mov  x21, x3
    mov  w22, w4
    // índice na fonte: '0'..'9' -> 0..9, 'A'..'Z' -> 10..35
    sub  w5, w2, #'0'
    cmp  w5, #9
    b.ls dch_have                       // b.ls = "menor ou igual" sem sinal
    sub  w5, w2, #'A'
    cmp  w5, #25
    b.hi dch_end                        // não é letra (ex.: espaço): não desenha
    add  w5, w5, #10
dch_have:
    adrp x6, font3x5
    add  x6, x6, :lo12:font3x5
    ldrh w23, [x6, w5, uxtw #1]         // 2 bytes por caractere
    mov  x24, #14                       // começa pelo bit 14
dch_loop:
    lsr  w5, w23, w24
    tbz  w5, #0, dch_next               // bit desligado: pula
    mov  x6, #14
    sub  x6, x6, x24                    // k = 14 - bit (0..14)
    mov  x7, #3
    udiv x8, x6, x7                     // linha  = k / 3
    msub x9, x8, x7, x6                 // coluna = k % 3
    madd x0, x9, x21, x19
    madd x1, x8, x21, x20
    mov  x2, x21
    mov  x3, x21
    mov  w4, w22
    bl   fill_rect
dch_next:
    subs x24, x24, #1
    b.ge dch_loop
dch_end:
    ldp  x23, x24, [sp, #48]
    ldp  x21, x22, [sp, #32]
    ldp  x19, x20, [sp, #16]
    ldp  x29, x30, [sp], #64
    ret

// draw_text(x0 = x, x1 = y, x2 = texto terminado em 0, x3 = escala, w4 = cor)
// Cada letra ocupa 3 colunas + 1 de espaço = 4*escala pixels.
    .type draw_text, %function
draw_text:
    stp  x29, x30, [sp, #-64]!
    mov  x29, sp
    stp  x19, x20, [sp, #16]
    stp  x21, x22, [sp, #32]
    str  x23, [sp, #48]
    mov  x19, x0
    mov  x20, x1
    mov  x21, x2
    mov  x22, x3
    mov  w23, w4
dt_loop:
    ldrb w2, [x21], #1                  // próximo caractere (e avança o ponteiro)
    cbz  w2, dt_end
    mov  x0, x19
    mov  x1, x20
    mov  x3, x22
    mov  w4, w23
    bl   draw_char
    add  x19, x19, x22, lsl #2          // x += 4*escala
    b    dt_loop
dt_end:
    ldr  x23, [sp, #48]
    ldp  x21, x22, [sp, #32]
    ldp  x19, x20, [sp, #16]
    ldp  x29, x30, [sp], #64
    ret

// draw_text_c(x0 = centro x, ...mesmos argumentos de draw_text): texto centralizado
    .type draw_text_c, %function
draw_text_c:
    mov  x5, x2
    mov  x6, #0                         // conta as letras
dtc_len:
    ldrb w7, [x5], #1
    cbz  w7, dtc_go
    add  x6, x6, #1
    b    dtc_len
dtc_go:
    lsl  x6, x6, #2                     // largura = letras*4*escala - escala
    mul  x6, x6, x3
    sub  x6, x6, x3
    asr  x6, x6, #1                     // metade
    sub  x0, x0, x6
    b    draw_text                      // tail call

// draw_number(x0 = x, x1 = y, x2 = valor, x3 = escala, w4 = cor, x5 = 1 se centralizado)
// Converte o número em texto (dividindo por 10 repetidamente) numa área da pilha.
    .type draw_number, %function
draw_number:
    stp  x29, x30, [sp, #-48]!
    mov  x29, sp
    add  x6, sp, #40                    // fim da área de texto (sp+16..sp+40)
    strb wzr, [x6]                      // terminador 0
    cmp  x2, #0
    csel x2, xzr, x2, lt
    mov  x7, #10
dn_digit:
    udiv x8, x2, x7                     // quociente
    msub x9, x8, x7, x2                 // resto = último dígito
    add  w9, w9, #'0'
    strb w9, [x6, #-1]!                 // grava de trás para frente
    mov  x2, x8
    cbnz x2, dn_digit
    mov  x2, x6
    cbz  x5, dn_left
    bl   draw_text_c
    b    dn_end
dn_left:
    bl   draw_text
dn_end:
    ldp  x29, x30, [sp], #48
    ret

// draw_bar(x0 = x, x1 = y, x2 = valor, x3 = máximo, w4 = cor)
    .type draw_bar, %function
draw_bar:
    stp  x29, x30, [sp, #-48]!
    mov  x29, sp
    stp  x19, x20, [sp, #16]
    stp  x21, x22, [sp, #32]
    mov  x19, x0
    mov  x20, x1
    mov  w21, w4
    cmp  x2, #0                         // largura = valor * BAR_W / máximo
    csel x2, xzr, x2, lt
    mov  x5, #BAR_W
    mul  x2, x2, x5
    cmp  x3, #1
    csinc x3, x3, xzr, ge               // máximo < 1 vira 1 (evita dividir por 0)
    udiv x22, x2, x3
    cmp  x22, x5
    csel x22, x5, x22, gt
    mov  x2, #BAR_W                     // fundo
    mov  x3, #BAR_H
    COR  w4, COL_BAR_BG
    bl   fill_rect
    mov  x0, x19                        // parte cheia
    mov  x1, x20
    mov  x2, x22
    mov  x3, #BAR_H
    mov  w4, w21
    bl   fill_rect
    ldp  x21, x22, [sp, #32]
    ldp  x19, x20, [sp, #16]
    ldp  x29, x30, [sp], #48
    ret

// draw_array_icons(x0 = status[], x1 = x[], x2 = y[], x3 = bytes, x4 = ícone)
// Desenha o ícone em cada tile ocupado (torres e muros).
    .type draw_array_icons, %function
draw_array_icons:
    stp  x29, x30, [sp, #-64]!
    mov  x29, sp
    stp  x19, x20, [sp, #16]
    stp  x21, x22, [sp, #32]
    stp  x23, x24, [sp, #48]
    mov  x19, x0
    mov  x20, x1
    mov  x21, x2
    mov  x22, x3
    mov  x23, x4
    mov  x24, #0
dai_loop:
    cmp  x24, x22
    b.ge dai_end
    ldr  x0, [x19, x24]
    cbz  x0, dai_next
    ldr  x1, [x20, x24]                 // centro do tile em pixels
    TILE_PX x1, x1, MAP_X0+TILE/2
    ldr  x2, [x21, x24]
    TILE_PX x2, x2, MAP_Y0+TILE/2
    mov  x0, x23
    mov  x3, #1
    bl   draw_icon
dai_next:
    add  x24, x24, #8
    b    dai_loop
dai_end:
    ldp  x23, x24, [sp, #48]
    ldp  x21, x22, [sp, #32]
    ldp  x19, x20, [sp, #16]
    ldp  x29, x30, [sp], #64
    ret

// =============================================================================
// A CENA: chamada a cada quadro, na ordem de trás para frente
// =============================================================================
    .type draw_scene, %function
draw_scene:
    stp  x29, x30, [sp, #-16]!
    mov  x29, sp

    adrp x0, frame_count
    ldr  x1, [x0, :lo12:frame_count]
    add  x1, x1, #1
    str  x1, [x0, :lo12:frame_count]

    mov  x0, #0                         // fundo dos painéis
    mov  x1, #0
    mov  x2, #BUF_W
    mov  x3, #BUF_H
    COR  w4, COL_PANEL
    bl   fill_rect

    // ---- dentro do mapa: tudo que passar da borda é cortado ----
    bl   set_clip_map
    bl   draw_map
    bl   draw_pregame
    bl   draw_buildings
    bl   draw_base
    bl   draw_nuke
    bl   draw_enemies
    bl   draw_projectiles
    bl   draw_player

    // ---- resto da tela ----
    bl   set_clip_full
    mov  x0, #(MAP_X0-1)                // moldura do mapa
    mov  x1, #(MAP_Y0-1)
    mov  x2, #(MAP_PX+2)
    mov  x3, #(MAP_PX+2)
    COR  w4, COL_LIMIT
    bl   draw_outline
    bl   draw_pregame_text
    bl   draw_hud
    bl   draw_buttons
    bl   draw_drag
    bl   draw_joysticks
    bl   draw_gameover

    ldp  x29, x30, [sp], #16
    ret

// ---- mapa em xadrez (mais escuro à noite) ----
    .type draw_map, %function
draw_map:
    stp  x29, x30, [sp, #-48]!
    mov  x29, sp
    stp  x19, x20, [sp, #16]
    stp  x21, x22, [sp, #32]

    COR  w21, COL_DAY_A
    COR  w22, COL_DAY_B
    adrp x0, day_time
    ldr  x0, [x0, :lo12:day_time]
    cmp  x0, #NIGHT_TIME
    b.gt dm_colors_ok                   // ainda é dia
    COR  w21, COL_NIGHT_A
    COR  w22, COL_NIGHT_B
dm_colors_ok:
    mov  x19, #0                        // linha (tile y)
dm_row:
    mov  x20, #0                        // coluna (tile x)
dm_col:
    add  x0, x19, x20
    tst  x0, #1                         // (x+y) par ou ímpar?
    csel w4, w21, w22, eq
    mov  x2, #TILE
    mov  x0, #MAP_X0
    madd x0, x20, x2, x0                // MAP_X0 + coluna*TILE
    mov  x1, #MAP_Y0
    madd x1, x19, x2, x1
    mov  x3, #TILE
    bl   fill_rect
    add  x20, x20, #1
    cmp  x20, #VIEW_TILES               // só os 31 tiles visíveis
    b.lt dm_col
    add  x19, x19, #1
    cmp  x19, #VIEW_TILES
    b.lt dm_row

    ldp  x21, x22, [sp, #32]
    ldp  x19, x20, [sp, #16]
    ldp  x29, x30, [sp], #48
    ret

// ---- fase pré-jogo: área permitida piscando + prévia da base + aviso ----
    .type draw_pregame, %function
draw_pregame:
    stp  x29, x30, [sp, #-16]!
    mov  x29, sp
    adrp x0, base_status
    ldr  x0, [x0, :lo12:base_status]
    cbnz x0, dp_end
    adrp x0, game_over
    ldr  x0, [x0, :lo12:game_over]
    cbnz x0, dp_end

    adrp x0, frame_count
    ldr  x0, [x0, :lo12:frame_count]
    tbz  x0, #4, dp_preview             // pisca: 16 quadros sim, 16 não
    mov  x0, #(MAP_X0+(BASE_MIN-VIEW_MIN)*TILE-1)
    mov  x1, #(MAP_Y0+(BASE_MIN-VIEW_MIN)*TILE-1)
    mov  x2, #((BASE_MAX-BASE_MIN+1)*TILE+2)
    mov  x3, #((BASE_MAX-BASE_MIN+1)*TILE+2)
    COR  w4, COL_YELLOW
    bl   draw_outline
dp_preview:
    adrp x0, pre_tx
    ldr  x0, [x0, :lo12:pre_tx]
    tbnz x0, #63, dp_text               // nenhum dedo no mapa
    adrp x1, pre_ty
    ldr  x1, [x1, :lo12:pre_ty]
    mov  x2, #-2
    COR  w3, COL_YELLOW
    bl   draw_tile_rect
    adrp x0, pre_tx
    ldr  x0, [x0, :lo12:pre_tx]
    adrp x1, pre_ty
    ldr  x1, [x1, :lo12:pre_ty]
    mov  x2, #2
    COR  w3, COL_BROWN
    bl   draw_tile_rect
dp_text:
dp_end:
    ldp  x29, x30, [sp], #16
    ret

// ---- aviso do pré-jogo (acima do mapa) ----
    .type draw_pregame_text, %function
draw_pregame_text:
    stp  x29, x30, [sp, #-16]!
    mov  x29, sp
    adrp x0, base_status
    ldr  x0, [x0, :lo12:base_status]
    cbnz x0, dpt_end
    adrp x0, game_over
    ldr  x0, [x0, :lo12:game_over]
    cbnz x0, dpt_end
    mov  x0, #(BUF_W/2)
    mov  x1, #3
    adrp x2, str_pre
    add  x2, x2, :lo12:str_pre
    mov  x3, #2
    COR  w4, COL_WHITE
    bl   draw_text_c
dpt_end:
    ldp  x29, x30, [sp], #16
    ret

// ---- muros e torres ----
    .type draw_buildings, %function
draw_buildings:
    stp  x29, x30, [sp, #-16]!
    mov  x29, sp
    adrp x0, wall_status
    add  x0, x0, :lo12:wall_status
    adrp x1, wall_x
    add  x1, x1, :lo12:wall_x
    adrp x2, wall_y
    add  x2, x2, :lo12:wall_y
    mov  x3, #800                       // WALL_BYTES (logic.s)
    mov  x4, #3
    bl   draw_array_icons

    adrp x0, tower1_status
    add  x0, x0, :lo12:tower1_status
    adrp x1, tower1_x
    add  x1, x1, :lo12:tower1_x
    adrp x2, tower1_y
    add  x2, x2, :lo12:tower1_y
    mov  x3, #128                       // TOWER1_BYTES
    mov  x4, #0
    bl   draw_array_icons

    adrp x0, tower2_status
    add  x0, x0, :lo12:tower2_status
    adrp x1, tower2_x
    add  x1, x1, :lo12:tower2_x
    adrp x2, tower2_y
    add  x2, x2, :lo12:tower2_y
    mov  x3, #64                        // TOWER2_BYTES
    mov  x4, #1
    bl   draw_array_icons

    adrp x0, tower3_status
    add  x0, x0, :lo12:tower3_status
    adrp x1, tower3_x
    add  x1, x1, :lo12:tower3_x
    adrp x2, tower3_y
    add  x2, x2, :lo12:tower3_y
    mov  x3, #32                        // TOWER3_BYTES
    mov  x4, #2
    bl   draw_array_icons

    ldp  x29, x30, [sp], #16
    ret

// ---- base: quadrado amarelo 12x12 com centro marrom ----
    .type draw_base, %function
draw_base:
    stp  x29, x30, [sp, #-16]!
    mov  x29, sp
    adrp x0, base_status
    ldr  x0, [x0, :lo12:base_status]
    cbz  x0, db_end
    adrp x0, base_x
    ldr  x0, [x0, :lo12:base_x]
    adrp x1, base_y
    ldr  x1, [x1, :lo12:base_y]
    mov  x2, #-2
    COR  w3, COL_YELLOW
    bl   draw_tile_rect
    adrp x0, base_x
    ldr  x0, [x0, :lo12:base_x]
    adrp x1, base_y
    ldr  x1, [x1, :lo12:base_y]
    mov  x2, #3
    COR  w3, COL_BROWN
    bl   draw_tile_rect
db_end:
    ldp  x29, x30, [sp], #16
    ret

// ---- nuke: bolinha piscando vermelho/branco ----
    .type draw_nuke, %function
draw_nuke:
    stp  x29, x30, [sp, #-16]!
    mov  x29, sp
    adrp x0, nuke_status
    ldr  x0, [x0, :lo12:nuke_status]
    cbz  x0, dnk_end
    adrp x0, nuke_x
    ldr  x0, [x0, :lo12:nuke_x]
    TILE_PX x0, x0, MAP_X0+TILE/2
    adrp x1, nuke_y
    ldr  x1, [x1, :lo12:nuke_y]
    TILE_PX x1, x1, MAP_Y0+TILE/2
    mov  x2, #4
    mov  x3, #0
    COR  w4, COL_RED
    COR  w5, COL_WHITE
    adrp x6, frame_count
    ldr  x6, [x6, :lo12:frame_count]
    tst  x6, #8
    csel w4, w4, w5, eq
    bl   draw_circle
dnk_end:
    ldp  x29, x30, [sp], #16
    ret

// ---- inimigos: percorre a enemy_table do logic.s ----
    .type draw_enemies, %function
draw_enemies:
    stp  x29, x30, [sp, #-96]!
    mov  x29, sp
    stp  x19, x20, [sp, #16]
    stp  x21, x22, [sp, #32]
    stp  x23, x24, [sp, #48]
    stp  x25, x26, [sp, #64]
    str  x27, [sp, #80]

    adrp x19, enemy_table
    add  x19, x19, :lo12:enemy_table
    mov  x20, #0                        // tipo 0..3
de_type:
    ldr  x21, [x19]                     // status[]
    ldp  x22, x23, [x19, #16]           // x[], y[]
    ldr  x24, [x19, #32]                // bytes
    adrp x0, enemy_inset
    add  x0, x0, :lo12:enemy_inset
    ldr  x25, [x0, x20, lsl #3]
    adrp x0, enemy_color
    add  x0, x0, :lo12:enemy_color
    ldr  w26, [x0, x20, lsl #2]
    mov  x27, #0
de_loop:
    cmp  x27, x24
    b.ge de_next_type
    ldr  x0, [x21, x27]
    cbz  x0, de_next
    ldr  x0, [x22, x27]                 // contorno escuro
    ldr  x1, [x23, x27]
    mov  x2, x25
    COR  w3, COL_DARK
    bl   draw_tile_rect
    ldr  x0, [x22, x27]                 // miolo colorido
    ldr  x1, [x23, x27]
    add  x2, x25, #1
    mov  w3, w26
    bl   draw_tile_rect
de_next:
    add  x27, x27, #8
    b    de_loop
de_next_type:
    add  x19, x19, #48
    add  x20, x20, #1
    cmp  x20, #4
    b.lt de_type

    ldr  x27, [sp, #80]
    ldp  x25, x26, [sp, #64]
    ldp  x23, x24, [sp, #48]
    ldp  x21, x22, [sp, #32]
    ldp  x19, x20, [sp, #16]
    ldp  x29, x30, [sp], #96
    ret

// ---- projéteis: quadradinhos 3x3 ----
// Posição em ponto fixo (1 tile = 256) -> pixels com a macro FP_PX
    .type draw_projectiles, %function
draw_projectiles:
    stp  x29, x30, [sp, #-32]!
    mov  x29, sp
    str  x19, [sp, #16]
    mov  x19, #0
dpj_loop:
    adrp x0, proj_status
    add  x0, x0, :lo12:proj_status
    ldr  x0, [x0, x19]
    cbz  x0, dpj_next
    adrp x0, proj_x
    add  x0, x0, :lo12:proj_x
    ldr  x0, [x0, x19]
    FP_PX x0, x0, MAP_X0-1
    adrp x1, proj_y
    add  x1, x1, :lo12:proj_y
    ldr  x1, [x1, x19]
    FP_PX x1, x1, MAP_Y0-1
    mov  x2, #3
    mov  x3, #3
    COR  w4, COL_PROJ
    bl   fill_rect
dpj_next:
    add  x19, x19, #8
    cmp  x19, #256                      // PROJ_BYTES (logic.s)
    b.lt dpj_loop
    ldr  x19, [sp, #16]
    ldp  x29, x30, [sp], #32
    ret

// ---- jogador: círculo branco com borda ----
    .type draw_player, %function
draw_player:
    stp  x29, x30, [sp, #-32]!
    mov  x29, sp
    stp  x19, x20, [sp, #16]
    adrp x0, base_status
    ldr  x0, [x0, :lo12:base_status]
    cbz  x0, dpl_end                    // ainda não entrou no mapa
    adrp x0, player_fx
    ldr  x19, [x0, :lo12:player_fx]
    FP_PX x19, x19, MAP_X0
    adrp x0, player_fy
    ldr  x20, [x0, :lo12:player_fy]
    FP_PX x20, x20, MAP_Y0
    mov  x0, x19
    mov  x1, x20
    mov  x2, #6
    mov  x3, #0
    COR  w4, COL_DARK
    bl   draw_circle
    mov  x0, x19
    mov  x1, x20
    mov  x2, #5
    mov  x3, #0
    COR  w4, COL_WHITE
    bl   draw_circle
dpl_end:
    ldp  x19, x20, [sp, #16]
    ldp  x29, x30, [sp], #32
    ret

// ---- painel esquerdo: pontos, vida, base, abates, dia/noite ----
// Pequena macro para não repetir as 6 linhas de cada texto
.macro TEXTO x, y, rotulo, escala, cor
    mov  x0, #\x
    mov  x1, #\y
    adrp x2, \rotulo
    add  x2, x2, :lo12:\rotulo
    mov  x3, #\escala
    COR  w4, \cor
    bl   draw_text
.endm

    .type draw_hud, %function
draw_hud:
    stp  x29, x30, [sp, #-16]!
    mov  x29, sp

    TEXTO 12, 14, str_pontos, 2, COL_GRAY
    mov  x0, #12
    mov  x1, #28
    adrp x2, score
    ldr  x2, [x2, :lo12:score]
    mov  x3, #3
    COR  w4, COL_WHITE
    mov  x5, #0
    bl   draw_number

    TEXTO 12, 56, str_vida, 2, COL_GRAY
    mov  x0, #12
    mov  x1, #70
    adrp x2, player_health
    ldr  x2, [x2, :lo12:player_health]
    adrp x3, max_player_health
    ldr  x3, [x3, :lo12:max_player_health]
    COR  w4, COL_RED
    bl   draw_bar

    TEXTO 12, 86, str_base, 2, COL_GRAY
    mov  x0, #12
    mov  x1, #100
    adrp x2, base_health
    ldr  x2, [x2, :lo12:base_health]
    adrp x3, max_base_health
    ldr  x3, [x3, :lo12:max_base_health]
    COR  w4, COL_YELLOW
    bl   draw_bar

    TEXTO 12, 118, str_abates, 2, COL_GRAY
    mov  x0, #12
    mov  x1, #132
    adrp x2, kill_count
    ldr  x2, [x2, :lo12:kill_count]
    mov  x3, #2
    COR  w4, COL_WHITE
    mov  x5, #0
    bl   draw_number

    // dia: day_time vai de 4000 a 3001 | noite: de 3000 a 0
    adrp x0, day_time
    ldr  x0, [x0, :lo12:day_time]
    cmp  x0, #NIGHT_TIME
    b.le hud_night
    TEXTO 12, 152, str_dia, 2, COL_DAYBAR
    mov  x0, #12
    mov  x1, #166
    adrp x2, day_time
    ldr  x2, [x2, :lo12:day_time]
    sub  x2, x2, #NIGHT_TIME
    mov  x3, #(DAY_TIME-NIGHT_TIME)
    COR  w4, COL_DAYBAR
    bl   draw_bar
    b    hud_hints
hud_night:
    TEXTO 12, 152, str_noite, 2, COL_NIGHTBAR
    mov  x0, #12
    mov  x1, #166
    adrp x2, day_time
    ldr  x2, [x2, :lo12:day_time]
    mov  x3, #NIGHT_TIME
    COR  w4, COL_NIGHTBAR
    bl   draw_bar
hud_hints:
    // dicas no rodapé de cada metade
    TEXTO 12, 340, str_mover, 2, COL_DIM
    TEXTO 742, 340, str_atirar, 2, COL_DIM

    ldp  x29, x30, [sp], #16
    ret

// ---- botões: torre1, torre2, torre3, muro, pá ----
// Moldura clara = dá para pagar; escura = não dá; amarela = sendo arrastado.
// Preço em laranja = torre bloqueada (mostra o preço do desbloqueio).
    .type draw_buttons, %function
draw_buttons:
    stp  x29, x30, [sp, #-80]!
    mov  x29, sp
    stp  x19, x20, [sp, #16]
    stp  x21, x22, [sp, #32]
    stp  x23, x24, [sp, #48]
    stp  x25, x26, [sp, #64]

    adrp x26, score
    ldr  x26, [x26, :lo12:score]        // x26 = pontos
    mov  x19, #0                        // x19 = botão k
dbt_loop:
    mov  x0, #BTN_STEP
    mov  x20, #BTN_X0
    madd x20, x19, x0, x20              // x20 = x do botão
    mov  x21, #-1                       // preço mostrado (-1 = nenhum)
    mov  x22, #1                        // 1 = dá para pagar
    mov  x23, #0                        // 1 = bloqueada
    cmp  x19, #3
    b.eq dbt_wall
    b.gt dbt_draw                       // k = 4: pá (sempre disponível)

    // torres: lê unlock, preço e preço do desbloqueio pela tabela btn_info
    adrp x0, btn_info
    add  x0, x0, :lo12:btn_info
    mov  x1, #24
    madd x0, x19, x1, x0
    ldp  x1, x2, [x0]
    ldr  x3, [x0, #16]
    ldr  x1, [x1]                       // desbloqueada?
    ldr  x2, [x2]                       // preço
    ldr  x3, [x3]                       // preço do desbloqueio
    cbnz x1, dbt_unlocked
    mov  x23, #1
    mov  x21, x3
    add  x4, x3, x2                     // precisa de desbloqueio + preço
    cmp  x26, x4
    cset x22, ge
    b    dbt_draw
dbt_unlocked:
    mov  x21, x2
    cmp  x26, x2
    cset x22, ge
    b    dbt_draw
dbt_wall:
    adrp x0, wall_price
    ldr  x21, [x0, :lo12:wall_price]
    cmp  x26, x21
    cset x22, ge

dbt_draw:
    // cor da moldura
    COR  w24, COL_BTN_ON
    COR  w25, COL_BTN_OFF
    cmp  x22, #0
    csel w24, w24, w25, ne
    adrp x0, drag_id
    ldr  x0, [x0, :lo12:drag_id]
    tbnz x0, #63, dbt_frame             // ninguém arrastando
    adrp x0, drag_type
    ldr  x0, [x0, :lo12:drag_type]
    cmp  x0, x19
    b.ne dbt_frame
    COR  w24, COL_YELLOW
dbt_frame:
    mov  x0, x20
    mov  x1, #BTN_Y0
    mov  x2, #BTN_W
    mov  x3, #BTN_H
    mov  w4, w24
    bl   fill_rect
    add  x0, x20, #2
    mov  x1, #(BTN_Y0+2)
    mov  x2, #(BTN_W-4)
    mov  x3, #(BTN_H-4)
    COR  w4, COL_BTN_BG
    bl   fill_rect

    mov  x0, x19                        // ícone em escala 3 (24x24)
    add  x1, x20, #(BTN_W/2)
    mov  x2, #(BTN_Y0+BTN_H/2)
    mov  x3, #3
    bl   draw_icon

    tbnz x21, #63, dbt_next             // sem preço (pá)
    COR  w4, COL_WHITE
    COR  w5, COL_DIM
    cmp  x22, #0
    csel w4, w4, w5, ne
    COR  w5, COL_ORANGE
    cmp  x23, #0
    csel w4, w4, w5, eq
    add  x0, x20, #(BTN_W/2)
    mov  x1, #(BTN_Y0+BTN_H+4)
    mov  x2, x21
    mov  x3, #2
    mov  x5, #1                         // centralizado
    bl   draw_number
dbt_next:
    add  x19, x19, #1
    cmp  x19, #BTN_COUNT
    b.lt dbt_loop

    ldp  x25, x26, [sp, #64]
    ldp  x23, x24, [sp, #48]
    ldp  x21, x22, [sp, #32]
    ldp  x19, x20, [sp, #16]
    ldp  x29, x30, [sp], #80
    ret

// ---- construção sendo arrastada ----
    .type draw_drag, %function
draw_drag:
    stp  x29, x30, [sp, #-48]!
    mov  x29, sp
    stp  x19, x20, [sp, #16]
    stp  x21, x22, [sp, #32]
    adrp x0, drag_id
    ldr  x0, [x0, :lo12:drag_id]
    tbnz x0, #63, dd_end
    adrp x19, drag_type
    ldr  x19, [x19, :lo12:drag_type]
    adrp x0, drag_tx
    ldr  x20, [x0, :lo12:drag_tx]
    tbnz x20, #63, dd_free              // fora do mapa
    adrp x0, drag_ty
    ldr  x21, [x0, :lo12:drag_ty]
    // contorno do tile alvo (vermelho para a pá)
    TILE_PX x0, x20, MAP_X0-2
    TILE_PX x1, x21, MAP_Y0-2
    mov  x2, #(TILE+4)
    mov  x3, #(TILE+4)
    COR  w4, COL_WHITE
    COR  w5, COL_RED
    cmp  x19, #4
    csel w4, w5, w4, eq
    bl   draw_outline
    mov  x0, x19
    TILE_PX x1, x20, MAP_X0+TILE/2
    TILE_PX x2, x21, MAP_Y0+TILE/2
    mov  x3, #1
    bl   draw_icon
    b    dd_end
dd_free:
    // ainda fora do mapa: ícone grande acima do dedo
    mov  x0, x19
    adrp x1, drag_x
    ldr  x1, [x1, :lo12:drag_x]
    adrp x2, drag_y
    ldr  x2, [x2, :lo12:drag_y]
    sub  x2, x2, #DRAG_OFF
    mov  x3, #2
    bl   draw_icon
dd_end:
    ldp  x21, x22, [sp, #32]
    ldp  x19, x20, [sp, #16]
    ldp  x29, x30, [sp], #48
    ret

// ---- joysticks: anel na origem + pino ----
    .type draw_joysticks, %function
draw_joysticks:
    stp  x29, x30, [sp, #-16]!
    mov  x29, sp
    adrp x0, joyL
    add  x0, x0, :lo12:joyL
    COR  w1, COL_KNOB_L
    bl   draw_one_joy
    adrp x0, joyR
    add  x0, x0, :lo12:joyR
    COR  w1, COL_KNOB_R
    bl   draw_one_joy
    ldp  x29, x30, [sp], #16
    ret

// draw_one_joy(x0 = bloco do joystick, w1 = cor do pino)
    .type draw_one_joy, %function
draw_one_joy:
    stp  x29, x30, [sp, #-32]!
    mov  x29, sp
    stp  x19, x20, [sp, #16]
    mov  x19, x0
    mov  w20, w1
    ldr  x0, [x19, #J_ID]
    cmn  x0, #1
    b.eq doj_end                        // dedo não está encostado
    ldp  x0, x1, [x19, #J_OX]
    mov  x2, #JOY_R
    mov  x3, #(JOY_R-2)
    COR  w4, COL_RING
    bl   draw_circle
    ldp  x0, x1, [x19, #J_KX]
    mov  x2, #KNOB_R
    mov  x3, #0
    mov  w4, w20
    bl   draw_circle
doj_end:
    ldp  x19, x20, [sp, #16]
    ldp  x29, x30, [sp], #32
    ret

// ---- tela de fim de jogo ----
    .type draw_gameover, %function
draw_gameover:
    stp  x29, x30, [sp, #-16]!
    mov  x29, sp
    adrp x0, game_over
    ldr  x0, [x0, :lo12:game_over]
    cbz  x0, dgo_end

    mov  x0, #(MAP_X0+20)
    mov  x1, #110
    mov  x2, #(MAP_PX-40)
    mov  x3, #130
    COR  w4, COL_DARK
    bl   fill_rect
    mov  x0, #(MAP_X0+20)
    mov  x1, #110
    mov  x2, #(MAP_PX-40)
    mov  x3, #130
    COR  w4, COL_RED
    bl   draw_outline

    mov  x0, #(BUF_W/2)
    mov  x1, #124
    adrp x2, str_fim
    add  x2, x2, :lo12:str_fim
    mov  x3, #4
    COR  w4, COL_RED
    bl   draw_text_c

    mov  x0, #(BUF_W/2)
    mov  x1, #160
    adrp x2, str_pontos
    add  x2, x2, :lo12:str_pontos
    mov  x3, #2
    COR  w4, COL_GRAY
    bl   draw_text_c

    mov  x0, #(BUF_W/2)
    mov  x1, #176
    adrp x2, score
    ldr  x2, [x2, :lo12:score]
    mov  x3, #3
    COR  w4, COL_WHITE
    mov  x5, #1
    bl   draw_number

    adrp x0, over_ticks                 // a dica só aparece após 1 s
    ldr  x0, [x0, :lo12:over_ticks]
    cmp  x0, #RESTART_DELAY
    b.lt dgo_end
    mov  x0, #(BUF_W/2)
    mov  x1, #212
    adrp x2, str_recomecar
    add  x2, x2, :lo12:str_recomecar
    mov  x3, #2
    COR  w4, COL_WHITE
    bl   draw_text_c
dgo_end:
    ldp  x29, x30, [sp], #16
    ret

    .section .note.GNU-stack,"",%progbits
