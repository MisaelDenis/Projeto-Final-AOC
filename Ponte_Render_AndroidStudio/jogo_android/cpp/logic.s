// =============================================================================
// logic.s  -  REGRAS DO JOGO (versão Android, controle por toque)
// -----------------------------------------------------------------------------
// Este arquivo só cuida das regras: inimigos, torres, muros, base, nuke,
// projéteis e pontuação. Ele NÃO desenha nada e NÃO lê toques diretamente.
//
// Quem chama estas funções é o game.s (a thread do jogo):
//   game_init()                         reinicia tudo (volta para a fase pré-jogo)
//   game_update()                       avança 1 "tick" (1/60 s)
//   game_place_base(x0=tx, x1=ty)       pré-jogo: posiciona a base e começa
//   game_move_player(x0=vx, x1=vy)      move o jogador (ponto fixo, 1/256 tile)
//   game_fire(x0=vx, x1=vy)             dispara um projétil com essa velocidade
//   game_build(x0=tipo, x1=tx, x2=ty)   tipo: 0=torre1 1=torre2 2=torre3 3=muro
//   game_sell(x0=tx, x1=ty)             "pá": vende o que estiver no tile
//
// MUDANÇAS EM RELAÇÃO À VERSÃO DE TERMINAL
//  - game_input (teclado) foi removida; agora há uma função por ação.
//  - spell1 (ataque teleguiado) foi trocado por projéteis em linha reta.
//  - A base começa com base_status = 0 (fase pré-jogo) e só é colocada por
//    game_place_base. O relógio do dia só anda depois disso.
//  - O registrador x18 deixou de ser usado: no Android ele é RESERVADO pelo
//    sistema (Shadow Call Stack). Usar x18 pode derrubar o app.
//  - Os símbolos globais agora são ".hidden": continuam visíveis para os
//    outros arquivos .s da MESMA biblioteca, mas não são exportados no .so.
//    Sem isso, o linker recusa "adrp" em símbolos globais de uma biblioteca
//    compartilhada.
// =============================================================================

// Macro: torna um símbolo visível para game.s e render.s, mas escondido
// para fora da biblioteca libteste0.so
.macro EXPORTA nome
    .global \nome
    .hidden \nome
.endm

// ---------------- Funções -----------------
EXPORTA game_init
EXPORTA game_update
EXPORTA game_place_base
EXPORTA game_move_player
EXPORTA game_fire
EXPORTA game_build
EXPORTA game_sell

// ---------------- Variáveis (lidas pelo render.s / game.s) -----------------
EXPORTA player_x
EXPORTA player_y
EXPORTA player_fx
EXPORTA player_fy
EXPORTA player_health

EXPORTA proj_x
EXPORTA proj_y
EXPORTA proj_status

EXPORTA base_x
EXPORTA base_y
EXPORTA base_health
EXPORTA base_status

EXPORTA score
EXPORTA game_over
EXPORTA kill_count
EXPORTA day_time
EXPORTA night_time
EXPORTA max_player_health
EXPORTA max_base_health

EXPORTA tower1_x
EXPORTA tower1_y
EXPORTA tower1_status
EXPORTA tower1_price
EXPORTA tower1_unlock_price
EXPORTA tower1_unlock

EXPORTA tower2_x
EXPORTA tower2_y
EXPORTA tower2_status
EXPORTA tower2_price
EXPORTA tower2_unlock_price
EXPORTA tower2_unlock

EXPORTA tower3_x
EXPORTA tower3_y
EXPORTA tower3_status
EXPORTA tower3_price
EXPORTA tower3_unlock_price
EXPORTA tower3_unlock

EXPORTA wall_x
EXPORTA wall_y
EXPORTA wall_status
EXPORTA wall_price

EXPORTA nuke_x
EXPORTA nuke_y
EXPORTA nuke_status
EXPORTA nuke_despawn_cd

EXPORTA enemy_table

// Constantes
.equ INF_WORLD_LIM, 0
.equ SUP_WORLD_LIM, 40

.equ INF_PLAYER_LIM, 5
.equ SUP_PLAYER_LIM, 35

.equ DAY_TIME, 4000
.equ NIGHT_TIME, 3000
.equ INITIAL_SCORE, 100
.equ INFINITE, 999

.equ BASE_X, 20
.equ BASE_Y, 20
.equ BASE_HEALTH, 200
.equ BASE_MIN, 7            // NOVO: a base só pode ficar entre 7 e 33
.equ BASE_MAX, 33           //       (longe das bordas onde os inimigos nascem)

.equ PLAYER_HEALTH, 100
.equ PLAYER_HEALTH_REGEN_TIME, 100
.equ PLAYER_HEALTH_REGEN, 10
.equ SPLAYER_X, 20
.equ SPLAYER_Y, 18

// ---- NOVO: projéteis (substituem o spell1) ----
// Posições em PONTO FIXO: 1 tile = 256 unidades. O centro do tile t é
// t*256 + 128. Assim o jogador e os tiros andam "entre" os tiles.
.equ FP_ONE, 256
.equ PROJ_COUNT, 32                 // no máximo 32 tiros na tela
.equ PROJ_BYTES, PROJ_COUNT*8       // cada vetor tem 32 posições de 8 bytes
.equ PROJ_DAMAGE, 80                // dano de cada tiro
.equ PROJ_CD, 15                    // ticks entre tiros (60/15 = 4 tiros/s)
.equ PROJ_LIFE, 200                 // MUDOU (era 45): atravessar o mapa leva no máximo
                                    // 41 tiles / 0,25 tile por tick = 164 ticks, então
                                    // o tiro só some ao ACERTAR um inimigo ou SAIR do mapa
.equ PROJ_HIT, 160                  // raio da colisão (160/256 = 0,6 tile)

.equ TOWER1_HEALTH, 100
.equ TOWER1_DAMAGE, 30
.equ TOWER1_RANGE, 7
.equ TOWER1_AGGRO, 3
.equ TOWER1_ATTACK_CD, 30
.equ TOWER1_PRICE, 35
.equ TOWER1_UNLOCK_PRICE, 100
.equ TOWER1_BYTES, 128

.equ TOWER2_HEALTH, 140
.equ TOWER2_DAMAGE, 45
.equ TOWER2_RANGE, 5
.equ TOWER2_AGGRO, 3
.equ TOWER2_ATTACK_CD, 45
.equ TOWER2_PRICE, 50
.equ TOWER2_UNLOCK_PRICE, 250
.equ TOWER2_BYTES, 64

.equ TOWER3_HEALTH, 80
.equ TOWER3_DAMAGE, 60
.equ TOWER3_RANGE, 10
.equ TOWER3_AGGRO, 2
.equ TOWER3_ATTACK_CD, 30
.equ TOWER3_PRICE, 60
.equ TOWER3_UNLOCK_PRICE, 500
.equ TOWER3_BYTES, 32

.equ WALL_HEALTH, 400
.equ WALL_AGGRO, 0
.equ WALL_PRICE, 10
.equ WALL_BYTES, 800

.equ ZOMBIE_HEALTH, 100
.equ ZOMBIE_SPEED, 35
.equ ZOMBIE_ATTACK_CD, 40
.equ ZOMBIE_DAMAGE, 20
.equ ZOMBIE_AGGRO, 3 // 'player aggro'
.equ ZOMBIE_SCORE, 4
.equ ZOMBIE_BYTES, 1600

.equ NUKE_DESPAWN_CD, 120

.equ CHASER1_HEALTH, 210
.equ CHASER1_SPEED, 10
.equ CHASER1_ATTACK_CD, 80
.equ CHASER1_DAMAGE, 40
.equ CHASER1_AGGRO, 31 // 'player aggro'
.equ CHASER1_SCORE, 5
.equ CHASER1_BYTES, 192

.equ FLYER1_HEALTH, 80
.equ FLYER1_SPEED, 25
.equ FLYER1_ATTACK_CD, 60
.equ FLYER1_DAMAGE, 30
.equ FLYER1_AGGRO, 3 // 'player aggro'
.equ FLYER1_SCORE, 7
.equ FLYER1_BYTES, 800

.equ TANK1_HEALTH, 750
.equ TANK1_SPEED, 40
.equ TANK1_ATTACK_CD, 140
.equ TANK1_DAMAGE, 80
.equ TANK1_AGGRO, 0 // 'player aggro'
.equ TANK1_SCORE, 20
.equ TANK1_BYTES, 400

// Memoria
.section .data
.align 3
player_x: .quad SPLAYER_X
player_y: .quad SPLAYER_Y
player_fx: .quad SPLAYER_X*FP_ONE+128     // NOVO: posição fina (ponto fixo)
player_fy: .quad SPLAYER_Y*FP_ONE+128
player_health: .quad PLAYER_HEALTH

day_time: .quad DAY_TIME

base_x: .quad BASE_X
base_y: .quad BASE_Y
base_health: .quad BASE_HEALTH

// NOVO: tabela de inimigos. Cada linha descreve um tipo (48 bytes):
//   endereço de status, health, x, y, tamanho do vetor em bytes, pontos.
// Com ela, um único laço percorre os 4 tipos (usado pelos projéteis e pelo
// render.s). Fica em .data (e não em .rodata) porque contém endereços, que o
// carregador do Android precisa ajustar quando abre a biblioteca.
// Ordem dos tipos = a mesma do código original: 0 zumbi, 1 voador,
// 2 perseguidor, 3 tanque.
.align 3
enemy_table:
    .quad zombie_status,  zombie_health,  zombie_x,  zombie_y,  ZOMBIE_BYTES,  ZOMBIE_SCORE
    .quad flyer1_status,  flyer1_health,  flyer1_x,  flyer1_y,  FLYER1_BYTES,  FLYER1_SCORE
    .quad chaser1_status, chaser1_health, chaser1_x, chaser1_y, CHASER1_BYTES, CHASER1_SCORE
    .quad tank1_status,   tank1_health,   tank1_x,   tank1_y,   TANK1_BYTES,   TANK1_SCORE

.section .rodata
.align 3
zombie_spawn_cds: .quad 40, 20, 35, 10, 20, 10, 8, 6, 5, 4
chaser1_spawn_cds: .quad 80, INFINITE, 70, 60, 5, 30, 20, 10, 9, 8
flyer1_spawn_cds: .quad INFINITE, 100, 25, 40, 30, 25, 20, 10, 8, 6
tank1_spawn_cds: .quad INFINITE, INFINITE, INFINITE, INFINITE, 70, 50, 40, 30, 20, 10

spawn_min_x:  .quad 0,  5, 21, 37,  0, 37,  0,  5, 21, 37
spawn_min_y:  .quad 0,  0,  0,  0, 14, 14, 28, 37, 37, 28
spawn_width:  .quad 4, 15, 15,  4,  4,  4,  4, 15, 15,  4
spawn_height: .quad 13, 4,  4, 13, 13, 13, 13,  4,  4, 13

nuke_spawn_min_x:  .quad  5, 15, 26,  5, 15, 26,  5,  5, 31, 31
nuke_spawn_min_y:  .quad  5,  5,  5, 31, 31, 31, 10, 21, 10, 21
nuke_spawn_width:  .quad 10, 11, 10, 10, 11, 10,  5,  5,  5,  5
nuke_spawn_height: .quad  5,  5,  5,  5,  5,  5, 11, 10, 11, 10
nuke_spawn_cds: .quad 200, 250, 300, 350, 400, 450, 500, 550, 600, 650

night_time: .quad NIGHT_TIME
max_player_health: .quad PLAYER_HEALTH
max_base_health: .quad BASE_HEALTH

tower1_price: .quad TOWER1_PRICE
tower1_unlock_price: .quad TOWER1_UNLOCK_PRICE
tower2_price: .quad TOWER2_PRICE
tower2_unlock_price: .quad TOWER2_UNLOCK_PRICE
tower3_price: .quad TOWER3_PRICE
tower3_unlock_price: .quad TOWER3_UNLOCK_PRICE
wall_price: .quad WALL_PRICE

.section .bss
.align 3
player_health_regen: .space 8

// NOVO: projéteis (um vetor por campo, igual ao estilo do resto do código)
proj_cd: .space 8                   // recarga do disparo
proj_x: .space PROJ_BYTES           // posição (ponto fixo)
proj_y: .space PROJ_BYTES
proj_vx: .space PROJ_BYTES          // velocidade por tick (ponto fixo)
proj_vy: .space PROJ_BYTES
proj_life: .space PROJ_BYTES        // ticks restantes
proj_status: .space PROJ_BYTES      // 0 = livre, 1 = voando

score: .space 8
game_over: .space 8
game_wave: .space 8
kill_count: .space 8
rng_state: .space 8

base_status: .space 8

tower1_x: .space TOWER1_BYTES
tower1_y: .space TOWER1_BYTES
tower1_health: .space TOWER1_BYTES
tower1_status: .space TOWER1_BYTES
tower1_unlock: .space 8
tower1_attack_cd: .space TOWER1_BYTES

tower2_x: .space TOWER2_BYTES
tower2_y: .space TOWER2_BYTES
tower2_health: .space TOWER2_BYTES
tower2_status: .space TOWER2_BYTES
tower2_unlock: .space 8
tower2_attack_cd: .space TOWER2_BYTES

tower3_x: .space TOWER3_BYTES
tower3_y: .space TOWER3_BYTES
tower3_health: .space TOWER3_BYTES
tower3_status: .space TOWER3_BYTES
tower3_unlock: .space 8
tower3_attack_cd: .space TOWER3_BYTES

wall_x: .space WALL_BYTES
wall_y: .space WALL_BYTES
wall_health: .space WALL_BYTES
wall_status: .space WALL_BYTES

nuke_x: .space 8
nuke_y: .space 8
nuke_spawn_cd: .space 8
nuke_despawn_cd: .space 8
nuke_status: .space 8

zombie_x: .space ZOMBIE_BYTES
zombie_y: .space ZOMBIE_BYTES
zombie_health: .space ZOMBIE_BYTES
zombie_status: .space ZOMBIE_BYTES
zombie_speed: .space ZOMBIE_BYTES
zombie_attack_cd: .space ZOMBIE_BYTES
zombie_spawn_cd: .space 8

chaser1_x: .space CHASER1_BYTES
chaser1_y: .space CHASER1_BYTES
chaser1_health: .space CHASER1_BYTES
chaser1_status: .space CHASER1_BYTES
chaser1_speed: .space CHASER1_BYTES
chaser1_attack_cd: .space CHASER1_BYTES
chaser1_spawn_cd: .space 8

flyer1_x: .space FLYER1_BYTES
flyer1_y: .space FLYER1_BYTES
flyer1_health: .space FLYER1_BYTES
flyer1_status: .space FLYER1_BYTES
flyer1_speed: .space FLYER1_BYTES
flyer1_attack_cd: .space FLYER1_BYTES
flyer1_spawn_cd: .space 8

tank1_x: .space TANK1_BYTES
tank1_y: .space TANK1_BYTES
tank1_health: .space TANK1_BYTES
tank1_status: .space TANK1_BYTES
tank1_speed: .space TANK1_BYTES
tank1_attack_cd: .space TANK1_BYTES
tank1_spawn_cd: .space 8


// -----------------------------------------------------------------------------------------------------------



.section .text
.balign 4
.type game_init, %function
game_init:
    // Player & Game Reset
    adrp x0, player_x
    add x0, x0, :lo12:player_x
    mov x1, #SPLAYER_X
    str x1, [x0]
    
    adrp x0, player_y
    add x0, x0, :lo12:player_y
    mov x1, #SPLAYER_Y
    str x1, [x0]
    
    adrp x0, player_health
    add x0, x0, :lo12:player_health
    mov x1, #PLAYER_HEALTH
    str x1, [x0]

    adrp x0, player_health_regen
    add x0, x0, :lo12:player_health_regen
    mov x1, #PLAYER_HEALTH_REGEN_TIME
    str x1, [x0]

    // NOVO: zera os projéteis (substitui o reset do spell1)
    mov x0, #0
    proj_reset_loop:
        adrp x1, proj_status
        add x1, x1, :lo12:proj_status
        str xzr, [x1, x0]

        add x0, x0, #8
        cmp x0, #PROJ_BYTES
        b.lt proj_reset_loop

    adrp x1, proj_cd
    add x1, x1, :lo12:proj_cd
    str xzr, [x1]

    // NOVO: posição fina do jogador (centro do tile inicial)
    adrp x0, player_fx
    add x0, x0, :lo12:player_fx
    mov x1, #(SPLAYER_X*FP_ONE+128)
    str x1, [x0]

    adrp x0, player_fy
    add x0, x0, :lo12:player_fy
    mov x1, #(SPLAYER_Y*FP_ONE+128)
    str x1, [x0]
    
    adrp x0, score
    add x0, x0, :lo12:score
    mov x1, #INITIAL_SCORE
    str x1, [x0]
    
    adrp x0, game_over
    add x0, x0, :lo12:game_over
    str xzr, [x0]

    adrp x0, game_wave
    add x0, x0, :lo12:game_wave
    str xzr, [x0]

    adrp x0, day_time
    add x0, x0, :lo12:day_time
    mov x1, #DAY_TIME
    str x1, [x0]

    adrp x0, kill_count
    add x0, x0, :lo12:kill_count
    str xzr, [x0]

    adrp x0, nuke_status
    add x0, x0, :lo12:nuke_status
    str xzr, [x0]

    adrp x0, nuke_x
    add x0, x0, :lo12:nuke_x
    str xzr, [x0]

    adrp x0, nuke_y
    add x0, x0, :lo12:nuke_y
    str xzr, [x0]

    adrp x0, nuke_spawn_cd
    add x0, x0, :lo12:nuke_spawn_cd
    mov x1, #100 //sortear por nuke_spawn_cds dps
    str x1, [x0]

    adrp x0, nuke_despawn_cd
    add x0, x0, :lo12:nuke_despawn_cd
    str xzr, [x0]

    // Base Reset (base_status = 0 -> fase pré-jogo: o jogador escolhe onde pôr)
    adrp x0, base_x
    add x0, x0, :lo12:base_x
    mov x1, #BASE_X
    str x1, [x0]
    
    adrp x0, base_y
    add x0, x0, :lo12:base_y
    mov x1, #BASE_Y
    str x1, [x0]
    
    adrp x0, base_health
    add x0, x0, :lo12:base_health
    mov x1, #BASE_HEALTH
    str x1, [x0]
    
    adrp x0, base_status
    add x0, x0, :lo12:base_status
    str xzr, [x0]

    // Tower Reset
    mov x0, #0
    tower1_reset_loop:
        adrp x1, tower1_x
        add x1, x1, :lo12:tower1_x
        mov x2, #0
        str x2, [x1, x0]

        adrp x1, tower1_y
        add x1, x1, :lo12:tower1_y
        mov x2, #0
        str x2, [x1, x0]
        
        adrp x1, tower1_status
        add x1, x1, :lo12:tower1_status    
        str xzr, [x1, x0]

        adrp x1, tower1_health
        add x1, x1, :lo12:tower1_health
        mov x2, #TOWER1_HEALTH
        str x2, [x1, x0]

        adrp x1, tower1_attack_cd
        add x1, x1, :lo12:tower1_attack_cd
        str xzr, [x1, x0]

        add x0, x0, #8
        cmp x0, #TOWER1_BYTES
        b.lt tower1_reset_loop
    adrp x0, tower1_unlock
    add x0, x0, :lo12:tower1_unlock
    str xzr, [x0]
    
    mov x0, #0
    tower2_reset_loop:
        adrp x1, tower2_x
        add x1, x1, :lo12:tower2_x
        mov x2, #0
        str x2, [x1, x0]

        adrp x1, tower2_y
        add x1, x1, :lo12:tower2_y
        mov x2, #0
        str x2, [x1, x0]
        
        adrp x1, tower2_status
        add x1, x1, :lo12:tower2_status    
        str xzr, [x1, x0]

        adrp x1, tower2_health
        add x1, x1, :lo12:tower2_health
        mov x2, #TOWER2_HEALTH
        str x2, [x1, x0]

        adrp x1, tower2_attack_cd
        add x1, x1, :lo12:tower2_attack_cd
        str xzr, [x1, x0]

        add x0, x0, #8
        cmp x0, #TOWER2_BYTES
        b.lt tower2_reset_loop
    adrp x0, tower2_unlock
    add x0, x0, :lo12:tower2_unlock
    str xzr, [x0]

    mov x0, #0
    tower3_reset_loop:
        adrp x1, tower3_x
        add x1, x1, :lo12:tower3_x
        mov x2, #0
        str x2, [x1, x0]

        adrp x1, tower3_y
        add x1, x1, :lo12:tower3_y
        mov x2, #0
        str x2, [x1, x0]
        
        adrp x1, tower3_status
        add x1, x1, :lo12:tower3_status    
        str xzr, [x1, x0]

        adrp x1, tower3_health
        add x1, x1, :lo12:tower3_health
        mov x2, #TOWER3_HEALTH
        str x2, [x1, x0]

        adrp x1, tower3_attack_cd
        add x1, x1, :lo12:tower3_attack_cd
        str xzr, [x1, x0]

        add x0, x0, #8
        cmp x0, #TOWER3_BYTES
        b.lt tower3_reset_loop
    adrp x0, tower3_unlock
    add x0, x0, :lo12:tower3_unlock
    str xzr, [x0]

    // Wall Reset
    mov x0, #0
    wall_reset_loop:
        adrp x1, wall_x
        add x1, x1, :lo12:wall_x
        mov x2, #0
        str x2, [x1, x0]

        adrp x1, wall_y
        add x1, x1, :lo12:wall_y
        mov x2, #0
        str x2, [x1, x0]
        
        adrp x1, wall_status
        add x1, x1, :lo12:wall_status    
        str xzr, [x1, x0]

        adrp x1, wall_health
        add x1, x1, :lo12:wall_health
        mov x2, #WALL_HEALTH
        str x2, [x1, x0]

        add x0, x0, #8
        cmp x0, #WALL_BYTES
        b.lt wall_reset_loop

    // Zombie Reset
    mov x0, #0
    zombie_reset_loop:
        adrp x1, zombie_x
        add x1, x1, :lo12:zombie_x
        mov x2, #0
        str x2, [x1, x0]
        
        adrp x1, zombie_y
        add x1, x1, :lo12:zombie_y
        mov x2, #0
        str x2, [x1, x0]
        
        adrp x1, zombie_health
        add x1, x1, :lo12:zombie_health
        mov x2, #ZOMBIE_HEALTH
        str x2, [x1, x0]
        
        adrp x1, zombie_status
        add x1, x1, :lo12:zombie_status
        str xzr, [x1, x0]

        adrp x1, zombie_speed
        add x1, x1, :lo12:zombie_speed
        str xzr, [x1, x0]

        adrp x1, zombie_attack_cd
        add x1, x1, :lo12:zombie_attack_cd
        str xzr, [x1, x0]

        add x0, x0, #8
        cmp x0, #ZOMBIE_BYTES
        b.lt zombie_reset_loop

        adrp x0, zombie_spawn_cd
        add x0, x0, :lo12:zombie_spawn_cd
        adrp x1, zombie_spawn_cds
        add x1, x1, :lo12:zombie_spawn_cds
        ldr x1, [x1, #0]
        str x1, [x0]
    
    // Chaser1 Reset
    mov x0, #0
    chaser1_reset_loop:
        adrp x1, chaser1_x
        add x1, x1, :lo12:chaser1_x
        mov x2, #0
        str x2, [x1, x0]
        
        adrp x1, chaser1_y
        add x1, x1, :lo12:chaser1_y
        mov x2, #0
        str x2, [x1, x0]
        
        adrp x1, chaser1_health
        add x1, x1, :lo12:chaser1_health
        mov x2, #CHASER1_HEALTH
        str x2, [x1, x0]
        
        adrp x1, chaser1_status
        add x1, x1, :lo12:chaser1_status
        str xzr, [x1, x0]

        adrp x1, chaser1_speed
        add x1, x1, :lo12:chaser1_speed
        str xzr, [x1, x0]

        adrp x1, chaser1_attack_cd
        add x1, x1, :lo12:chaser1_attack_cd
        str xzr, [x1, x0]

        add x0, x0, #8
        cmp x0, #CHASER1_BYTES
        b.lt chaser1_reset_loop

        adrp x0, chaser1_spawn_cd
        add x0, x0, :lo12:chaser1_spawn_cd
        adrp x1, chaser1_spawn_cds
        add x1, x1, :lo12:chaser1_spawn_cds
        ldr x1, [x1, #16]
        str x1, [x0]

    // Flyer1 Reset
    mov x0, #0
    flyer1_reset_loop:
        adrp x1, flyer1_x
        add x1, x1, :lo12:flyer1_x
        mov x2, #0
        str x2, [x1, x0]
        
        adrp x1, flyer1_y
        add x1, x1, :lo12:flyer1_y
        mov x2, #0
        str x2, [x1, x0]
        
        adrp x1, flyer1_health
        add x1, x1, :lo12:flyer1_health
        mov x2, #FLYER1_HEALTH
        str x2, [x1, x0]
        
        adrp x1, flyer1_status
        add x1, x1, :lo12:flyer1_status
        str xzr, [x1, x0]

        adrp x1, flyer1_speed
        add x1, x1, :lo12:flyer1_speed
        str xzr, [x1, x0]

        adrp x1, flyer1_attack_cd
        add x1, x1, :lo12:flyer1_attack_cd
        str xzr, [x1, x0]

        add x0, x0, #8
        cmp x0, #FLYER1_BYTES
        b.lt flyer1_reset_loop

        adrp x0, flyer1_spawn_cd
        add x0, x0, :lo12:flyer1_spawn_cd
        adrp x1, flyer1_spawn_cds
        add x1, x1, :lo12:flyer1_spawn_cds
        ldr x1, [x1, #8]
        str x1, [x0]

    // Tank1 Reset
    mov x0, #0
    tank1_reset_loop:
        adrp x1, tank1_x
        add x1, x1, :lo12:tank1_x
        mov x2, #0
        str x2, [x1, x0]
        
        adrp x1, tank1_y
        add x1, x1, :lo12:tank1_y
        mov x2, #0
        str x2, [x1, x0]
        
        adrp x1, tank1_health
        add x1, x1, :lo12:tank1_health
        mov x2, #TANK1_HEALTH
        str x2, [x1, x0]
        
        adrp x1, tank1_status
        add x1, x1, :lo12:tank1_status
        str xzr, [x1, x0]

        adrp x1, tank1_speed
        add x1, x1, :lo12:tank1_speed
        str xzr, [x1, x0]

        adrp x1, tank1_attack_cd
        add x1, x1, :lo12:tank1_attack_cd
        str xzr, [x1, x0]

        add x0, x0, #8
        cmp x0, #TANK1_BYTES
        b.lt tank1_reset_loop

        adrp x0, tank1_spawn_cd
        add x0, x0, :lo12:tank1_spawn_cd
        adrp x1, tank1_spawn_cds
        add x1, x1, :lo12:tank1_spawn_cds
        ldr x1, [x1, #8]
        str x1, [x0]

    end_init:
        adrp x0, rng_state
        add  x0, x0, :lo12:rng_state
        mrs  x1, cntvct_el0
        orr  x1, x1, #1
        str  x1, [x0]
        ret



.type game_update, %function
game_update:
    stp x19, x30, [sp, #-16]!   // MUDOU: salva também x30, pois agora chamamos proj_update

    adrp x2, game_over
    add x2, x2, :lo12:game_over
    ldr x3, [x2]
    cbnz x3, end_update

    // MUDOU: a checagem da base veio para cima. Assim o relógio do dia
    // não anda durante a fase pré-jogo.
    adrp x2, base_status
    add x2, x2, :lo12:base_status
    ldr x3, [x2]
    cbz x3, end_update

    adrp x2, day_time
    add x2, x2, :lo12:day_time
    ldr x3, [x2]
    cbnz x3, same_day
    mov x3, #DAY_TIME
    str x3, [x2]

    same_day:
    sub x3, x3, #1
    str x3, [x2]

    adrp x1, nuke_status
    add x1, x1, :lo12:nuke_status
    ldr x1, [x1]
    cbz x1, end_nuke_pickup
    nuke_pickup:
        adrp x1, player_x
        add x1, x1, :lo12:player_x
        ldr x1, [x1]
        adrp x2, player_y
        add x2, x2, :lo12:player_y
        ldr x2, [x2]

        adrp x3, nuke_x
        add x3, x3, :lo12:nuke_x
        ldr x3, [x3]
        adrp x4, nuke_y
        add x4, x4, :lo12:nuke_y
        ldr x4, [x4]

        cmp x1, x3
        b.ne end_nuke_pickup
        cmp x2, x4
        b.ne end_nuke_pickup
        
        adrp x1, nuke_status
        add x1, x1, :lo12:nuke_status
        str xzr, [x1]
        
        adrp x1, nuke_spawn_cd
        add x1, x1, :lo12:nuke_spawn_cd
        mov x2, #100
        str x2, [x1] // sortear dps em nuke_spawn_cds
        
        adrp x1, nuke_despawn_cd
        add x1, x1, :lo12:nuke_despawn_cd
        str xzr, [x1]

        mov x10, #0
        nuke_kill_loop:
            
            cbnz x10, end_zombie_nuke_load
            zombie_nuke_load:
                adrp x1, zombie_status
                add x1, x1, :lo12:zombie_status
                mov x2, #ZOMBIE_BYTES
            end_zombie_nuke_load:
      
            cmp x10, #1
            b.ne end_flyer1_nuke_load
            flyer1_nuke_load:
                adrp x1, flyer1_status
                add x1, x1, :lo12:flyer1_status
                mov x2, #FLYER1_BYTES
            end_flyer1_nuke_load:
            
            cmp x10, #2
            b.ne end_chaser1_nuke_load
            chaser1_nuke_load:
                adrp x1, chaser1_status
                add x1, x1, :lo12:chaser1_status
                mov x2, #CHASER1_BYTES
            end_chaser1_nuke_load:
            
            cmp x10, #3
            b.ne end_tank1_nuke_load
            tank1_nuke_load:
                adrp x1, tank1_status
                add x1, x1, :lo12:tank1_status
                mov x2, #TANK1_BYTES
            end_tank1_nuke_load:
            
            mov x11, #-8
            enemy_nuke_loop:
                add x11, x11, #8
                cmp x11, x2
                b.ge end_enemy_nuke_loop

                ldr x3, [x1, x11]
                cbz x3, enemy_nuke_loop

                str xzr, [x1, x11]
                adrp x3, kill_count
                add x3, x3, :lo12:kill_count
                ldr x4, [x3]
                add x4, x4, #1
                str x4, [x3]

                b enemy_nuke_loop
            end_enemy_nuke_loop:

            nuke_kill_next:
                add x10, x10, #1
                cmp x10, #3
                b.le nuke_kill_loop
        end_nuke_kill_loop:

    end_nuke_pickup:

    adrp x2, nuke_despawn_cd
    add x2, x2, :lo12:nuke_despawn_cd
    ldr x3, [x2]
    cbnz x3, end_nuke_can_spawn

    adrp x2, nuke_spawn_cd
    add x2, x2, :lo12:nuke_spawn_cd
    ldr x3, [x2]
    cbnz x3, end_nuke_can_spawn
    nuke_can_spawn:
        //sortear dps em nuke_spawn_cds
        mov x3, #100
        str x3, [x2]

        adrp x12, nuke_x
        add x12, x12, :lo12:nuke_x 
        adrp x13, nuke_y
        add x13, x13, :lo12:nuke_y 

        adrp x1, nuke_status
        add x1, x1, :lo12:nuke_status
        mov x2, #1
        str x2, [x1]

        adrp x1, nuke_despawn_cd
        add x1, x1, :lo12:nuke_despawn_cd
        mov x2, #NUKE_DESPAWN_CD
        str x2, [x1]

        adrp x4, rng_state
        add  x4, x4, :lo12:rng_state
        ldr  x0, [x4]
        mrs  x1, cntvct_el0
        eor  x0, x0, x1
        eor  x0, x0, x0, lsl #13
        eor  x0, x0, x0, lsr #7
        eor  x0, x0, x0, lsl #17
        orr  x0, x0, #1
        str  x0, [x4]
        // Sorteia regiao (0 a 9) pelos bits altos
        lsr  x2, x0, #16
        mov  x1, #10
        udiv x3, x2, x1
        msub x3, x3, x1, x2
        lsl  x3, x3, #3           // x3 = regiao * 8

        // Carregando Regiao
        adrp x4, nuke_spawn_min_x
        add  x4, x4, :lo12:nuke_spawn_min_x
        ldr  x5, [x4, x3]            // x5 = min_x

        adrp x4, nuke_spawn_width
        add  x4, x4, :lo12:nuke_spawn_width
        ldr  x6, [x4, x3]            // x6 = width

        adrp x4, nuke_spawn_min_y
        add  x4, x4, :lo12:nuke_spawn_min_y
        ldr  x7, [x4, x3]            // x7 = min_y

        adrp x4, nuke_spawn_height
        add  x4, x4, :lo12:nuke_spawn_height
        ldr  x8, [x4, x3]            // x8 = height

        // Calculando a abcissa aleatória
        lsr  x0, x0, #5
        eor  x0, x0, x0, lsl #13
        udiv x2, x0, x6              // x2 = x0 / width
        msub x2, x2, x6, x0          // x2 = x0 % width
        add  x5, x5, x2              // x5 = min_x + offset_x
        str  x5, [x12]         // nuke_x = x5

        // Calculando a ordenada aleatória
        lsr  x0, x0, #7
        eor  x0, x0, x0, lsl #11
        udiv x2, x0, x8              // x2 = x0 / height
        msub x2, x2, x8, x0          // x2 = x0 % height
        add  x7, x7, x2              // x7 = min_y + offset_y
        str  x7, [x13]      // nuke_y = x7
    end_nuke_can_spawn:

    adrp x2, nuke_despawn_cd
    add x2, x2, :lo12:nuke_despawn_cd
    ldr x3, [x2]
    cbz x3, end_nuke_despawn_loop

    nuke_despawn_loop:
        sub x3, x3, #1
        str x3, [x2]

        cbnz x3, end_nuke_despawn_loop
        adrp x1, nuke_status
        add x1, x1, :lo12:nuke_status
        str xzr, [x1]
        
        adrp x1, nuke_spawn_cd
        add x1, x1, :lo12:nuke_spawn_cd
        mov x2, #100 // randomizar pelo nuke_spawn_cds dps
        str x2, [x1]
    end_nuke_despawn_loop:

    adrp x1, nuke_spawn_cd
    add x1, x1, :lo12:nuke_spawn_cd
    ldr x2, [x1]
    cbz x2, update_projectiles

    sub x2, x2, #1
    str x2, [x1]

    update_projectiles:
    // MUDOU: todo o bloco do spell1 (ataque teleguiado) virou a função proj_update
    bl proj_update
    end_update_projectiles:

    adrp x2, player_health
    add x2, x2, :lo12:player_health
    ldr x3, [x2]
    cmp x3, #PLAYER_HEALTH
    b.eq set_game_wave

    adrp x3, player_health_regen
    add x3, x3, :lo12:player_health_regen
    ldr x4, [x3]
    cbz x4, player_can_regen
    sub x4, x4, #1
    str x4, [x3]
    b set_game_wave

    player_can_regen:
        ldr x4, [x2]
        add x4, x4, #PLAYER_HEALTH_REGEN
        mov x5, #PLAYER_HEALTH
        cmp x4, x5
        csel x4, x5, x4, gt
        str x4, [x2]
        mov x4, #PLAYER_HEALTH_REGEN_TIME
        str x4, [x3]

    set_game_wave:
        adrp x2, kill_count
        add x2, x2, :lo12:kill_count
        ldr x2, [x2]
        adrp x3, game_wave
        add x3, x3, :lo12:game_wave
        
        cmp x2, #50
        b.lt end_set_game_wave
        mov x4, #8
        str x4, [x3]
        
        cmp x2, #100
        b.lt end_set_game_wave
        mov x4, #16
        str x4, [x3]
        
        cmp x2, #200
        b.lt end_set_game_wave
        mov x4, #24
        str x4, [x3]
        
        cmp x2, #400
        b.lt end_set_game_wave
        mov x4, #32
        str x4, [x3]
        
        cmp x2, #600
        b.lt end_set_game_wave
        mov x4, #40
        str x4, [x3]

        cmp x2, #1000
        b.lt end_set_game_wave
        mov x4, #48
        str x4, [x3]

        cmp x2, #1200
        b.lt end_set_game_wave
        mov x4, #56
        str x4, [x3]

        cmp x2, #1500
        b.lt end_set_game_wave
        mov x4, #64
        str x4, [x3]

        cmp x2, #2500
        b.lt end_set_game_wave
        mov x4, #72
        str x4, [x3]
    end_set_game_wave:

    mov x19, #0
    enemy_type_loop:

    cmp x19, #0
    b.ne end_zombie_load
    zombie_load:
        adrp x10, zombie_status
        add x10, x10, :lo12:zombie_status

        adrp x11, zombie_health
        add x11, x11, :lo12:zombie_health    
        
        adrp x12, zombie_x
        add x12, x12, :lo12:zombie_x
        
        adrp x13, zombie_y
        add x13, x13, :lo12:zombie_y
    end_zombie_load:

    cmp x19, #1
    b.ne end_flyer1_load
    flyer1_load:
        adrp x10, flyer1_status
        add x10, x10, :lo12:flyer1_status

        adrp x11, flyer1_health
        add x11, x11, :lo12:flyer1_health    
        
        adrp x12, flyer1_x
        add x12, x12, :lo12:flyer1_x
        
        adrp x13, flyer1_y
        add x13, x13, :lo12:flyer1_y
    end_flyer1_load:

    cmp x19, #2
    b.ne end_chaser1_load
    chaser1_load:
        adrp x10, chaser1_status
        add x10, x10, :lo12:chaser1_status

        adrp x11, chaser1_health
        add x11, x11, :lo12:chaser1_health    
        
        adrp x12, chaser1_x
        add x12, x12, :lo12:chaser1_x
        
        adrp x13, chaser1_y
        add x13, x13, :lo12:chaser1_y
    end_chaser1_load:

    cmp x19, #3
    b.ne end_tank1_load
    tank1_load:
        adrp x10, tank1_status
        add x10, x10, :lo12:tank1_status

        adrp x11, tank1_health
        add x11, x11, :lo12:tank1_health    
        
        adrp x12, tank1_x
        add x12, x12, :lo12:tank1_x
        
        adrp x13, tank1_y
        add x13, x13, :lo12:tank1_y
    end_tank1_load:

    mov x15, #0 // i = 0
    enemy_loop:
        ldr x2, [x10, x15] // x2 = enemy_status, x10 = &enemy_status, x15 = i
        cbz x2, enemy_spawn
        b enemy_alive

    enemy_spawn:
        adrp x7, game_wave
        add x7, x7, :lo12:game_wave
        ldr x7, [x7]

        cbnz x19, end_spawn_zombie
        spawn_zombie:
            adrp x4, day_time
            add x4, x4, :lo12:day_time
            ldr x4, [x4]
            cmp x4, #NIGHT_TIME
            b.gt enemy_next

            adrp x4, zombie_spawn_cd
            add  x4, x4, :lo12:zombie_spawn_cd
            
            adrp x5, zombie_spawn_cds
            add x5, x5, :lo12:zombie_spawn_cds
            
            adrp x1, zombie_speed
            add  x1, x1, :lo12:zombie_speed 
            
            adrp x2, zombie_attack_cd
            add  x2, x2, :lo12:zombie_attack_cd

            mov x8, #ZOMBIE_HEALTH
        end_spawn_zombie:

        cmp x19, #1
        b.ne end_spawn_flyer1
        spawn_flyer1:
            adrp x4, day_time
            add x4, x4, :lo12:day_time
            ldr x4, [x4]
            cmp x4, #NIGHT_TIME
            b.gt enemy_next

            adrp x4, flyer1_spawn_cd
            add x4, x4, :lo12:flyer1_spawn_cd
            
            adrp x5, flyer1_spawn_cds
            add x5, x5, :lo12:flyer1_spawn_cds

            ldr x6, [x5, x7]
            cmp x6, #INFINITE
            b.eq enemy_next
            
            adrp x1, flyer1_speed
            add  x1, x1, :lo12:flyer1_speed 
            
            adrp x2, flyer1_attack_cd
            add  x2, x2, :lo12:flyer1_attack_cd
            
            mov x8, #FLYER1_HEALTH
        end_spawn_flyer1:

        cmp x19, #2
        b.ne end_spawn_chaser1
        spawn_chaser1:
            adrp x4, day_time
            add x4, x4, :lo12:day_time
            ldr x4, [x4]
            cmp x4, #NIGHT_TIME
            b.gt enemy_next

            adrp x4, chaser1_spawn_cd
            add x4, x4, :lo12:chaser1_spawn_cd
            
            adrp x5, chaser1_spawn_cds
            add x5, x5, :lo12:chaser1_spawn_cds

            ldr x6, [x5, x7]
            cmp x6, #INFINITE
            b.eq enemy_next
            
            adrp x1, chaser1_speed
            add  x1, x1, :lo12:chaser1_speed 
            
            adrp x2, chaser1_attack_cd
            add  x2, x2, :lo12:chaser1_attack_cd
            
            mov x8, #CHASER1_HEALTH
        end_spawn_chaser1:

        cmp x19, #3
        b.ne end_spawn_tank1
        spawn_tank1:
            adrp x4, day_time
            add x4, x4, :lo12:day_time
            ldr x4, [x4]
            cmp x4, #NIGHT_TIME
            b.gt enemy_next

            adrp x4, tank1_spawn_cd
            add x4, x4, :lo12:tank1_spawn_cd
            
            adrp x5, tank1_spawn_cds
            add x5, x5, :lo12:tank1_spawn_cds

            ldr x6, [x5, x7]
            cmp x6, #INFINITE
            b.eq enemy_next
            
            adrp x1, tank1_speed
            add  x1, x1, :lo12:tank1_speed 
            
            adrp x2, tank1_attack_cd
            add  x2, x2, :lo12:tank1_attack_cd
            
            mov x8, #TANK1_HEALTH
        end_spawn_tank1:

        ldr  x9, [x4]
        cmp  x9, #0
        b.gt enemy_next

        adrp x7, game_wave
        add x7, x7, :lo12:game_wave
        ldr x7, [x7]
        ldr x5, [x5, x7]
        str x5, [x4]

        mov  x9, #1
        str  x9, [x10, x15]          // enemy_status[i] = 1
        str  x8, [x11, x15]          // enemy_health[i] = ENEMY_HEALTH

        str  xzr, [x1, x15] // enemy_speed[i] = 0
        str  xzr, [x2, x15] // enemy_attack_cd[i] = 0

        // Atualiza estado Xorshift64 misturado com o relogio
        adrp x4, rng_state
        add  x4, x4, :lo12:rng_state
        ldr  x0, [x4]
        mrs  x1, cntvct_el0
        eor  x0, x0, x1
        eor  x0, x0, x0, lsl #13
        eor  x0, x0, x0, lsr #7
        eor  x0, x0, x0, lsl #17
        orr  x0, x0, #1
        str  x0, [x4]
        // Sorteia regiao (0 a 9) pelos bits altos
        lsr  x2, x0, #16
        mov  x1, #10
        udiv x3, x2, x1
        msub x3, x3, x1, x2
        lsl  x3, x3, #3           // x3 = regiao * 8

        // Carregando Regiao
        adrp x4, spawn_min_x
        add  x4, x4, :lo12:spawn_min_x
        ldr  x5, [x4, x3]            // x5 = min_x

        adrp x4, spawn_width
        add  x4, x4, :lo12:spawn_width
        ldr  x6, [x4, x3]            // x6 = width

        adrp x4, spawn_min_y
        add  x4, x4, :lo12:spawn_min_y
        ldr  x7, [x4, x3]            // x7 = min_y

        adrp x4, spawn_height
        add  x4, x4, :lo12:spawn_height
        ldr  x8, [x4, x3]            // x8 = height

        // Calculando a abcissa aleatória
        lsr  x0, x0, #5
        eor  x0, x0, x0, lsl #13
        udiv x2, x0, x6              // x2 = x0 / width
        msub x2, x2, x6, x0          // x2 = x0 % width
        add  x5, x5, x2              // x5 = min_x + offset_x
        str  x5, [x12, x15]          // enemy_x[i] = x5

        // Calculando a ordenada aleatória
        lsr  x0, x0, #7
        eor  x0, x0, x0, lsl #11
        udiv x2, x0, x8              // x2 = x0 / height
        msub x2, x2, x8, x0          // x2 = x0 % height
        add  x7, x7, x2              // x7 = min_y + offset_y
        str  x7, [x13, x15]          // enemy_y[i] = x7

    // 2.2 - Movimentacao do inimigo em um eixo
    enemy_alive:
        cbnz x19, end_zombie_load2
        zombie_load2:
            adrp x2, zombie_attack_cd
            add x2, x2, :lo12:zombie_attack_cd

            adrp x3, zombie_speed
            add x3, x3, :lo12:zombie_speed
            
            ldr x4, [x2, x15]
            
            cbz x4, enemy_can_attack 
        end_zombie_load2:
        
        cmp x19, #1
        b.ne end_flyer1_load2
        flyer1_load2:
            adrp x2, flyer1_attack_cd
            add x2, x2, :lo12:flyer1_attack_cd

            adrp x3, flyer1_speed
            add x3, x3, :lo12:flyer1_speed
            
            ldr x4, [x2, x15]
            
            cbz x4, enemy_can_attack
        end_flyer1_load2:

        cmp x19, #2
        b.ne end_chaser1_load2
        chaser1_load2:
            adrp x2, chaser1_attack_cd
            add x2, x2, :lo12:chaser1_attack_cd

            adrp x3, chaser1_speed
            add x3, x3, :lo12:chaser1_speed
            
            ldr x4, [x2, x15]
            
            cbz x4, enemy_can_attack
        end_chaser1_load2:

        cmp x19, #3
        b.ne end_tank1_load2
        tank1_load2:
            adrp x2, tank1_attack_cd
            add x2, x2, :lo12:tank1_attack_cd

            adrp x3, tank1_speed
            add x3, x3, :lo12:tank1_speed
            
            ldr x4, [x2, x15]
            
            cbz x4, enemy_can_attack
        end_tank1_load2:

        sub x4, x4, #1
        str x4, [x2, x15]        
        
        enemy_can_attack:
        
        ldr x4, [x3, x15]
        cbz x4, enemy_walk

        sub x4, x4, #1
        str x4, [x3, x15]
        b enemy_next

        enemy_walk:
            
            cbnz x19, end_zombie_speed_load
            zombie_speed_load:
                mov x4, #ZOMBIE_SPEED
            end_zombie_speed_load:

            cmp x19, #1
            b.ne end_flyer1_speed_load
            flyer1_speed_load:
                mov x4, #FLYER1_SPEED
            end_flyer1_speed_load:

            cmp x19, #2
            b.ne end_chaser1_speed_load
            chaser1_speed_load:
                mov x4, #CHASER1_SPEED
            end_chaser1_speed_load:
            
            cmp x19, #3
            b.ne end_tank1_speed_load
            tank1_speed_load:
                mov x4, #TANK1_SPEED
            end_tank1_speed_load:
            
            str x4, [x3, x15]

            ldr x2, [x12, x15] // x2 = enemy_x, x12 = &enemy_x, x15 = i
            ldr x3, [x13, x15] // x3 = enemy_y, x13 = &enemy_y, x15 = i
            
            cmp x19, #2
            b.eq player_aggro

            mov x9, #-8
            wall_aggro_loop:
                cmp x19, #1
                b.eq end_wall_aggro_loop

                add x9, x9, #8
                cmp x9, #WALL_BYTES
                b.ge end_wall_aggro_loop

                adrp x16, wall_status
                add x16, x16, :lo12:wall_status
                ldr x16, [x16, x9]
                cbz x16, wall_aggro_loop

                adrp x16, wall_x
                add x16, x16, :lo12:wall_x
                ldr x16, [x16, x9]
                
                adrp x17, wall_y
                add x17, x17, :lo12:wall_y
                ldr x17, [x17, x9]

                subs x4, x16, x2  // x4 = tower1_x - enemy_x
                cneg x6, x4, mi   // x6 = (buffer subs) ? -x4 : x4
                subs x5, x17, x3  // x5 = tower1_y - enemy_y
                cneg x7, x5, mi   // x7 = (buffer subs) ? -x5 : x5
                mov x14, #3

                cmp x6, #WALL_AGGRO
                b.gt wall_aggro_loop
                cmp x7, #WALL_AGGRO
                b.gt wall_aggro_loop
                b check_attack_range
            end_wall_aggro_loop:

            mov x9, #-8
            tower1_aggro_loop:
                add x9, x9, #8
                cmp x9, #TOWER1_BYTES
                b.ge end_tower1_aggro_loop

                adrp x16, tower1_status
                add x16, x16, :lo12:tower1_status
                ldr x16, [x16, x9]
                cbz x16, tower1_aggro_loop

                adrp x16, tower1_x
                add x16, x16, :lo12:tower1_x
                ldr x16, [x16, x9]
                
                adrp x17, tower1_y
                add x17, x17, :lo12:tower1_y
                ldr x17, [x17, x9]

                subs x4, x16, x2  // x4 = tower1_x - enemy_x
                cneg x6, x4, mi   // x6 = (buffer subs) ? -x4 : x4
                subs x5, x17, x3  // x5 = tower1_y - enemy_y
                cneg x7, x5, mi   // x7 = (buffer subs) ? -x5 : x5
                mov x14, #2

                cmp x6, #TOWER1_AGGRO
                b.gt tower1_aggro_loop
                cmp x7, #TOWER1_AGGRO
                b.gt tower1_aggro_loop
                b check_attack_range
            end_tower1_aggro_loop:

            mov x9, #-8
            tower2_aggro_loop:
                add x9, x9, #8
                cmp x9, #TOWER2_BYTES
                b.ge end_tower2_aggro_loop

                adrp x16, tower2_status
                add x16, x16, :lo12:tower2_status
                ldr x16, [x16, x9]
                cbz x16, tower2_aggro_loop

                adrp x16, tower2_x
                add x16, x16, :lo12:tower2_x
                ldr x16, [x16, x9]
                
                adrp x17, tower2_y
                add x17, x17, :lo12:tower2_y
                ldr x17, [x17, x9]

                subs x4, x16, x2  // x4 = tower2_x - enemy_x
                cneg x6, x4, mi   // x6 = (buffer subs) ? -x4 : x4
                subs x5, x17, x3  // x5 = tower2_y - enemy_y
                cneg x7, x5, mi   // x7 = (buffer subs) ? -x5 : x5
                mov x14, #4

                cmp x6, #TOWER2_AGGRO
                b.gt tower2_aggro_loop
                cmp x7, #TOWER2_AGGRO
                b.gt tower2_aggro_loop
                b check_attack_range
            end_tower2_aggro_loop:

            mov x9, #-8
            tower3_aggro_loop:
                add x9, x9, #8
                cmp x9, #TOWER3_BYTES
                b.ge end_tower3_aggro_loop

                adrp x16, tower3_status
                add x16, x16, :lo12:tower3_status
                ldr x16, [x16, x9]
                cbz x16, tower3_aggro_loop

                adrp x16, tower3_x
                add x16, x16, :lo12:tower3_x
                ldr x16, [x16, x9]
                
                adrp x17, tower3_y
                add x17, x17, :lo12:tower3_y
                ldr x17, [x17, x9]

                subs x4, x16, x2  // x4 = tower3_x - enemy_x
                cneg x6, x4, mi   // x6 = (buffer subs) ? -x4 : x4
                subs x5, x17, x3  // x5 = tower3_y - enemy_y
                cneg x7, x5, mi   // x7 = (buffer subs) ? -x5 : x5
                mov x14, #5

                cmp x6, #TOWER3_AGGRO
                b.gt tower3_aggro_loop
                cmp x7, #TOWER3_AGGRO
                b.gt tower3_aggro_loop
                b check_attack_range
            end_tower3_aggro_loop:

            player_aggro:
                adrp x16, player_x
                add x16, x16, :lo12:player_x
                ldr x16, [x16] // x16 = player_x
                adrp x17, player_y
                add x17, x17, :lo12:player_y
                ldr x17, [x17] // x17 = player_y

                subs x4, x16, x2    // x4 = player_x - enemy_x
                cneg x6, x4, mi     // x6 = (buffer subs) ? -x4 : x4
                subs x5, x17, x3    // x5 = player_y - enemy_y
                cneg x7, x5, mi     // x7 = (buffer subs) ? -x5 : x5
                                    // x6 = deltaX
                                    // x7 = deltaY
                mov x14, #0
                orr  x8, x6, x7
                
                cbnz x19, end_zombie_aggro_check
                zombie_aggro_check:
                    cmp  x8, #ZOMBIE_AGGRO
                    b.le check_attack_range
                end_zombie_aggro_check:
                
                cmp x19, #1
                b.ne end_flyer1_aggro_check
                flyer1_aggro_check:
                    cmp x8, #FLYER1_AGGRO
                    b.le check_attack_range
                end_flyer1_aggro_check:

                cmp x19, #2
                b.ne end_chaser1_aggro_check
                chaser1_aggro_check:
                    cmp x8, #CHASER1_AGGRO
                    b.le check_attack_range
                end_chaser1_aggro_check:

                cmp x19, #3
                b.ne end_tank1_aggro_check
                tank1_aggro_check:
                    cmp x8, #TANK1_AGGRO
                    b.le check_attack_range
                end_tank1_aggro_check:

            base_aggro:
                mov  x14, #1

                adrp x16, base_x
                add  x16, x16, :lo12:base_x
                ldr  x16, [x16]
                adrp x17, base_y
                add  x17, x17, :lo12:base_y
                ldr  x17, [x17]

                subs x4, x16, x2             // x4 = base_x - enemy_x
                cneg x6, x4, mi              // x6 = deltaX
                subs x5, x17, x3             // x5 = base_y - enemy_y
                cneg x7, x5, mi              // x7 = deltaY

            check_attack_range:
                orr x8, x6, x7
                cmp x8, #1
                b.le enemy_attack_logic
                
                // Escolhe eixo proporcionalmente a deltaX e deltaY (trajetoria em linha reta)
                adrp x16, rng_state
                add  x16, x16, :lo12:rng_state
                ldr  x0, [x16]
                eor  x0, x0, x0, lsl #13
                eor  x0, x0, x0, lsr #7
                eor  x0, x0, x0, lsl #17
                str  x0, [x16]

                add  x9, x6, x7          // x9 = deltaX + deltaY (sempre >= 2 aqui)
                lsr  x0, x0, #16
                udiv x8, x0, x9
                msub x8, x8, x9, x0      // x8 = rng % (deltaX + deltaY)
                cmp  x8, x6
                b.ge enemy_walk_y

            enemy_walk_x:
                cmp x6, #0
                cset x8, ne // x8 = incremento do passo do inimigo
                cmp  x4, #0 // x4 = thing_x - enemy_x
                cneg x8, x8, lt // x8 = x4 < 0 ? -x8 : x8
                add  x2, x2, x8
                str  x2, [x12, x15]
                b enemy_next

            enemy_walk_y:
                cmp x7, #0
                cset x8, ne // x8 = incremento do passo do inimigo
                cmp  x5, #0 // x5 = thing_y - enemy_y
                cneg x8, x8, lt // x8 = x4 < 0 ? -x8 : x8
                add  x3, x3, x8
                str  x3, [x13, x15]
                b enemy_next
            
            enemy_attack_logic:

                cbnz x19, end_zombie_attack_cd_load
                zombie_attack_cd_load:
                    adrp x16, zombie_attack_cd
                    add x16, x16, :lo12:zombie_attack_cd
                    ldr x17, [x16, x15]
                    mov x0, #ZOMBIE_ATTACK_CD
                end_zombie_attack_cd_load:

                cmp x19, #1
                b.ne end_flyer1_attack_cd_load
                flyer1_attack_cd_load:
                    adrp x16, flyer1_attack_cd
                    add x16, x16, :lo12:flyer1_attack_cd
                    ldr x17, [x16, x15]                
                    mov x0, #FLYER1_ATTACK_CD
                end_flyer1_attack_cd_load:    

                cmp x19, #2
                b.ne end_chaser1_attack_cd_load
                chaser1_attack_cd_load:
                    adrp x16, chaser1_attack_cd
                    add x16, x16, :lo12:chaser1_attack_cd
                    ldr x17, [x16, x15]                
                    mov x0, #CHASER1_ATTACK_CD
                end_chaser1_attack_cd_load:            

                cmp x19, #3
                b.ne end_tank1_attack_cd_load
                tank1_attack_cd_load:
                    adrp x16, tank1_attack_cd
                    add x16, x16, :lo12:tank1_attack_cd
                    ldr x17, [x16, x15]                
                    mov x0, #TANK1_ATTACK_CD
                end_tank1_attack_cd_load:            

                cbnz x17, enemy_next
                str x0, [x16, x15]   // MUDOU: era x18 (reservado no Android)

                cbz x14, enemy_target_player
                
                cmp x14, #1
                b.eq enemy_target_base
                
                cmp x14, #2
                b.eq enemy_target_tower1

                cmp x14, #3
                b.eq enemy_target_wall
              
                cmp x14, #4
                b.eq enemy_target_tower2

                cmp x14, #5
                b.eq enemy_target_tower3

                enemy_target_player:
                    adrp x8, player_health
                    add x8, x8, :lo12:player_health
                    b enemy_attack

                enemy_target_base: 
                    adrp x8, base_health
                    add x8, x8, :lo12:base_health
                    b enemy_attack

                enemy_target_tower1:
                    adrp x8, tower1_health
                    add x8, x8, :lo12:tower1_health
                    add x8, x8, x9
                    b enemy_attack

                enemy_target_tower2:
                    adrp x8, tower2_health
                    add x8, x8, :lo12:tower2_health
                    add x8, x8, x9
                    b enemy_attack

                enemy_target_tower3:
                    adrp x8, tower3_health
                    add x8, x8, :lo12:tower3_health
                    add x8, x8, x9
                    b enemy_attack

                enemy_target_wall:
                    adrp x8, wall_health
                    add x8, x8, :lo12:wall_health
                    add x8, x8, x9
                    b enemy_attack

                enemy_attack:
                    ldr x2, [x8]
                    
                    cbnz x19, end_zombie_damage_load
                    zombie_damage_load:
                        sub x2, x2, #ZOMBIE_DAMAGE
                    end_zombie_damage_load:

                    cmp x19, #1
                    b.ne end_flyer1_damage_load
                    flyer1_damage_load:
                        sub x2, x2, #FLYER1_DAMAGE
                    end_flyer1_damage_load:

                    cmp x19, #2
                    b.ne end_chaser1_damage_load
                    chaser1_damage_load:
                        sub x2, x2, #CHASER1_DAMAGE
                    end_chaser1_damage_load:

                    cmp x19, #3
                    b.ne end_tank1_damage_load
                    tank1_damage_load:
                        sub x2, x2, #TANK1_DAMAGE
                    end_tank1_damage_load:

                    cmp x2, #0
                    csel x2, xzr, x2, lt       
                    str x2, [x8]

                    cmp x2, #0
                    b.gt enemy_next

                    cmp x14, #1
                    b.le game_end

                    cmp x14, #2
                    b.eq enemy_destroy_tower1

                    cmp x14, #3
                    b.eq enemy_destroy_wall

                    cmp x14, #4
                    b.eq enemy_destroy_tower2

                    cmp x14, #5
                    b.eq enemy_destroy_tower3

                    enemy_destroy_tower1:
                        adrp x8, tower1_status
                        add x8, x8, :lo12:tower1_status
                        str xzr, [x8, x9]
                        b enemy_next

                    enemy_destroy_tower2:
                        adrp x8, tower2_status
                        add x8, x8, :lo12:tower2_status
                        str xzr, [x8, x9]
                        b enemy_next

                    enemy_destroy_tower3:
                        adrp x8, tower3_status
                        add x8, x8, :lo12:tower3_status
                        str xzr, [x8, x9]
                        b enemy_next

                    enemy_destroy_wall:
                        adrp x8, wall_status
                        add x8, x8, :lo12:wall_status
                        str xzr, [x8, x9]
                        b enemy_next

                    game_end:
                        adrp x2, game_over
                        add x2, x2, :lo12:game_over
                        mov x3, #1
                        str x3, [x2]
                        b end_update

    // 2.3 - Incremento do i e verificando a condicao de loop
    enemy_next:

        cbnz x19, end_zombie_last_load
        zombie_last_load:
            adrp x4, zombie_spawn_cd
            add x4, x4, :lo12:zombie_spawn_cd
            mov x16, #ZOMBIE_BYTES
        end_zombie_last_load:
        
        cmp x19, #1
        b.ne end_flyer1_last_load
        flyer1_last_load:
            adrp x4, flyer1_spawn_cd
            add x4, x4, :lo12:flyer1_spawn_cd
            mov x16, #FLYER1_BYTES
        end_flyer1_last_load:
        
        cmp x19, #2
        b.ne end_chaser1_last_load
        chaser1_last_load:
            adrp x4, chaser1_spawn_cd
            add x4, x4, :lo12:chaser1_spawn_cd
            mov x16, #CHASER1_BYTES
        end_chaser1_last_load:
        
        cmp x19, #3
        b.ne end_tank1_last_load
        tank1_last_load:
            adrp x4, tank1_spawn_cd
            add x4, x4, :lo12:tank1_spawn_cd
            mov x16, #TANK1_BYTES
        end_tank1_last_load:

        add x15, x15, #8
        cmp x15, x16
        b.lt enemy_loop
        b spawn_cd

    spawn_cd:
        ldr x5, [x4]
        sub x5, x5, #1
        cmp x5, #0
        csel x5, xzr, x5, lt
        str x5, [x4]

        cmp x19, #3
        b.gt tower_type_loop

        add x19, x19, #1
        cmp x19, #3
        b.le enemy_type_loop

    // 3 - Tower 1 Loop
    mov x19, #0
    tower_type_loop:
    cbnz x19, end_tower1_load
    tower1_load:
        adrp x10, tower1_status
        add x10, x10, :lo12:tower1_status
        
        adrp x11, tower1_x
        add x11, x11, :lo12:tower1_x
        
        adrp x12, tower1_y
        add x12, x12, :lo12:tower1_y
    end_tower1_load:

    cmp x19, #1
    b.ne end_tower2_load
    tower2_load:
        adrp x10, tower2_status
        add x10, x10, :lo12:tower2_status
        
        adrp x11, tower2_x
        add x11, x11, :lo12:tower2_x
        
        adrp x12, tower2_y
        add x12, x12, :lo12:tower2_y
    end_tower2_load:

    cmp x19, #2
    b.ne end_tower3_load
    tower3_load:
        adrp x10, tower3_status
        add x10, x10, :lo12:tower3_status
        
        adrp x11, tower3_x
        add x11, x11, :lo12:tower3_x
        
        adrp x12, tower3_y
        add x12, x12, :lo12:tower3_y
    end_tower3_load:

    mov x15, #0 // i = 0
    tower_loop:
        ldr x2, [x10, x15] // x2 = tower_status, x10 = &tower_status, x15 = i
        cbz x2, tower_next
        b tower_placed

    tower_placed:
        cbnz x19, end_tower1_attack_cd_load
        tower1_attack_cd_load:
            adrp x2, tower1_attack_cd
            add x2, x2, :lo12:tower1_attack_cd
        end_tower1_attack_cd_load:

        cmp x19, #1
        b.ne end_tower2_attack_cd_load
        tower2_attack_cd_load:
            adrp x2, tower2_attack_cd
            add x2, x2, :lo12:tower2_attack_cd
        end_tower2_attack_cd_load:

        cmp x19, #2
        b.ne end_tower3_attack_cd_load
        tower3_attack_cd_load:
            adrp x2, tower3_attack_cd
            add x2, x2, :lo12:tower3_attack_cd
        end_tower3_attack_cd_load:

        ldr x3, [x2, x15]
        cbz x3, tower_can_attack 

        sub x3, x3, #1
        str x3, [x2, x15]
        b tower_next

        tower_can_attack:
        ldr x2, [x11, x15]
        ldr x3, [x12, x15]
        
        tower_attack_loop:

            mov x9, #-8
            tower_attack_tank1:
                add x9, x9, #8
                cmp x9, #TANK1_BYTES
                b.ge end_tower_attack_tank1

                adrp x16, tank1_status
                add x16, x16, :lo12:tank1_status
                ldr x16, [x16, x9]
                cbz x16, tower_attack_tank1

                adrp x16, tank1_x
                add x16, x16, :lo12:tank1_x
                ldr x16, [x16, x9]
                
                adrp x17, tank1_y
                add x17, x17, :lo12:tank1_y
                ldr x17, [x17, x9]

                subs x4, x16, x2  // x4 = tank1_x - tower_x
                cneg x6, x4, mi   // x6 = (buffer subs) ? -x4 : x4
                subs x5, x17, x3  // x5 = tank1_y - tower_y
                cneg x7, x5, mi   // x7 = (buffer subs) ? -x5 : x5

                cmp x19, #0
                b.ne end_tower1_range_load3
                tower1_range_load3:
                    mov x1, #TOWER1_RANGE
                end_tower1_range_load3:

                cmp x19, #1
                b.ne end_tower2_range_load4
                tower2_range_load4:
                    mov x1, #TOWER2_RANGE
                end_tower2_range_load4:

                cmp x19, #2
                b.ne end_tower3_range_load4
                tower3_range_load4:
                    mov x1, #TOWER3_RANGE
                end_tower3_range_load4:

                cmp x6, x1
                b.gt tower_attack_tank1
                cmp x7, x1
                b.gt tower_attack_tank1
                mov x14, #3
                b tower_attack_logic
            end_tower_attack_tank1:

            mov x9, #-8
            tower_attack_chaser1:
                add x9, x9, #8
                cmp x9, #CHASER1_BYTES
                b.ge end_tower_attack_chaser1

                adrp x16, chaser1_status
                add x16, x16, :lo12:chaser1_status
                ldr x16, [x16, x9]
                cbz x16, tower_attack_chaser1

                adrp x16, chaser1_x
                add x16, x16, :lo12:chaser1_x
                ldr x16, [x16, x9]
                
                adrp x17, chaser1_y
                add x17, x17, :lo12:chaser1_y
                ldr x17, [x17, x9]

                subs x4, x16, x2  // x4 = chaser1_x - tower_x
                cneg x6, x4, mi   // x6 = (buffer subs) ? -x4 : x4
                subs x5, x17, x3  // x5 = chaser1_y - tower_y
                cneg x7, x5, mi   // x7 = (buffer subs) ? -x5 : x5

                cmp x19, #0
                b.ne end_tower1_range_load2
                tower1_range_load2:
                    mov x1, #TOWER1_RANGE
                end_tower1_range_load2:

                cmp x19, #1
                b.ne end_tower2_range_load3
                tower2_range_load3:
                    mov x1, #TOWER2_RANGE
                end_tower2_range_load3:

                cmp x19, #2
                b.ne end_tower3_range_load3
                tower3_range_load3:
                    mov x1, #TOWER3_RANGE
                end_tower3_range_load3:

                cmp x6, x1
                b.gt tower_attack_chaser1
                cmp x7, x1
                b.gt tower_attack_chaser1
                mov x14, #2
                b tower_attack_logic
            end_tower_attack_chaser1:

            cbz x19, end_tower_attack_flyer1

            mov x9, #-8
            tower_attack_flyer1:
                add x9, x9, #8
                cmp x9, #FLYER1_BYTES
                b.ge end_tower_attack_flyer1

                adrp x16, flyer1_status
                add x16, x16, :lo12:flyer1_status
                ldr x16, [x16, x9]
                cbz x16,tower_attack_flyer1

                adrp x16, flyer1_x
                add x16, x16, :lo12:flyer1_x
                ldr x16, [x16, x9]
                
                adrp x17, flyer1_y
                add x17, x17, :lo12:flyer1_y
                ldr x17, [x17, x9]

                subs x4, x16, x2  // x4 = flyer1_x - tower_x
                cneg x6, x4, mi   // x6 = (buffer subs) ? -x4 : x4
                subs x5, x17, x3  // x5 = flyer1_y - tower_y
                cneg x7, x5, mi   // x7 = (buffer subs) ? -x5 : x5

                cmp x19, #1
                b.ne end_tower2_range_load
                tower2_range_load:
                    mov x1, #TOWER2_RANGE
                end_tower2_range_load:

                cmp x19, #2
                b.ne end_tower3_range_load
                tower3_range_load:
                    mov x1, #TOWER3_RANGE
                end_tower3_range_load:

                cmp x6, x1
                b.gt tower_attack_flyer1
                cmp x7, x1
                b.gt tower_attack_flyer1
                mov x14, #1
                b tower_attack_logic
            end_tower_attack_flyer1:

            cmp x19, #2
            b.eq tower_next

            mov x9, #-8
            tower_attack_zombie:
                add x9, x9, #8
                cmp x9, #ZOMBIE_BYTES
                b.ge tower_next

                adrp x16, zombie_status
                add x16, x16, :lo12:zombie_status
                ldr x16, [x16, x9]
                cbz x16,tower_attack_zombie

                adrp x16, zombie_x
                add x16, x16, :lo12:zombie_x
                ldr x16, [x16, x9]
                
                adrp x17, zombie_y
                add x17, x17, :lo12:zombie_y
                ldr x17, [x17, x9]

                subs x4, x16, x2  // x4 = zombie_x - tower_x
                cneg x6, x4, mi   // x6 = (buffer subs) ? -x4 : x4
                subs x5, x17, x3  // x5 = zombie_y - tower_y
                cneg x7, x5, mi   // x7 = (buffer subs) ? -x5 : x5

                cbnz x19, end_tower1_range_load
                tower1_range_load:
                    mov x1, #TOWER1_RANGE
                end_tower1_range_load:

                cmp x19, #1
                b.ne end_tower2_range_load2
                tower2_range_load2:
                    mov x1, #TOWER2_RANGE
                end_tower2_range_load2:

                cmp x6, x1
                b.gt tower_attack_zombie
                cmp x7, x1
                b.gt tower_attack_zombie
                mov x14, #0
                b tower_attack_logic
            end_tower_attack_zombie:

            tower_attack_logic:
                cbnz x19, end_tower1_attack_cd_load2
                tower1_attack_cd_load2:
                    adrp x16, tower1_attack_cd
                    add x16, x16, :lo12:tower1_attack_cd

                    mov x2, #TOWER1_ATTACK_CD
                end_tower1_attack_cd_load2:
                
                cmp x19, #1
                b.ne end_tower2_attack_cd_load2
                tower2_attack_cd_load2:
                    adrp x16, tower2_attack_cd
                    add x16, x16, :lo12:tower2_attack_cd
                
                    mov x2, #TOWER2_ATTACK_CD
                end_tower2_attack_cd_load2:
                
                cmp x19, #2
                b.ne end_tower3_attack_cd_load2
                tower3_attack_cd_load2:
                    adrp x16, tower3_attack_cd
                    add x16, x16, :lo12:tower3_attack_cd
                
                    mov x2, #TOWER3_ATTACK_CD
                end_tower3_attack_cd_load2:

                ldr x17, [x16, x15]
                cbnz x17, tower_next
                str x2, [x16, x15]

                tower_attack:
                    cbnz x19, end_tower1_damage_load                 
                    tower1_damage_load:
                        mov x4, #TOWER1_DAMAGE
                    end_tower1_damage_load:
                    
                    cmp x19, #1
                    b.ne end_tower2_damage_load
                    tower2_damage_load:
                        mov x4, #TOWER2_DAMAGE
                    end_tower2_damage_load:
                    
                    cmp x19, #2
                    b.ne end_tower3_damage_load
                    tower3_damage_load:
                        mov x4, #TOWER3_DAMAGE
                    end_tower3_damage_load:

                    cbnz x14, end_zombie_health_load
                    zombie_health_load:
                        adrp x2, zombie_health
                        add x2, x2, :lo12:zombie_health
                        
                        adrp x8, zombie_status
                        add x8, x8, :lo12:zombie_status

                        mov x5, #ZOMBIE_SCORE
                    end_zombie_health_load:

                    cmp x14, #1
                    b.ne end_flyer1_health_load
                    flyer1_health_load:
                        adrp x2, flyer1_health
                        add x2, x2, :lo12:flyer1_health                    
                        
                        adrp x8, flyer1_status
                        add x8, x8, :lo12:flyer1_status

                        mov x5, #FLYER1_SCORE
                    end_flyer1_health_load:

                    cmp x14, #2
                    b.ne end_chaser1_health_load
                    chaser1_health_load:
                        adrp x2, chaser1_health
                        add x2, x2, :lo12:chaser1_health                    
                        
                        adrp x8, chaser1_status
                        add x8, x8, :lo12:chaser1_status

                        mov x5, #CHASER1_SCORE
                    end_chaser1_health_load:

                    cmp x14, #3
                    b.ne end_tank1_health_load
                    tank1_health_load:
                        adrp x2, tank1_health
                        add x2, x2, :lo12:tank1_health                    
                        
                        adrp x8, tank1_status
                        add x8, x8, :lo12:tank1_status

                        mov x5, #TANK1_SCORE
                    end_tank1_health_load:

                    ldr x3, [x2, x9]
                    sub x3, x3, x4
                    
                    cmp x3, #0
                    csel x3, xzr, x3, lt     
                    str x3, [x2, x9]

                    cmp x3, #0
                    b.gt tower_next

                    str xzr, [x8, x9]

                    adrp x2, kill_count
                    add x2, x2, :lo12:kill_count
                    ldr x3, [x2]
                    add x3, x3, #1
                    str x3, [x2]

                    adrp x2, score
                    add x2, x2, :lo12:score
                    ldr x3, [x2]
                    add x3, x3, x5
                    str x3, [x2]
                    
                    b tower_next

    tower_next:
        cbnz x19, end_tower1_last_load        
        tower1_last_load:
            mov x1, #TOWER1_BYTES
        end_tower1_last_load:

        cmp x19, #1
        b.ne end_tower2_last_load
        tower2_last_load:
            mov x1, #TOWER2_BYTES        
        end_tower2_last_load:

        cmp x19, #2
        b.ne end_tower3_last_load
        tower3_last_load:
            mov x1, #TOWER3_BYTES        
        end_tower3_last_load:

        add x15, x15, #8
        cmp x15, x1
        b.lt tower_loop
    end_tower_next:

    cmp x19, #1
    b.gt end_update

    add x19, x19, #1
    cmp x19, #2
    b.le tower_type_loop

    end_update:
        ldp x19, x30, [sp], #16
        ret

// =============================================================================
// proj_update  (NOVO - substitui o bloco do spell1 dentro de game_update)
// Move cada projétil, diminui sua vida e testa colisão com os 4 tipos de
// inimigo usando a enemy_table. Função "folha": não chama ninguém, por isso
// pode usar livremente x0-x17 sem salvar nada na pilha.
//
// Registradores:
//   x9  = deslocamento do projétil atual (i*8)
//   x4  = posição x do projétil   x7 = posição y (ponto fixo)
//   x11 = linha atual da enemy_table   x10 = quantos tipos faltam
//   x12..x17 = campos da linha (status, health, x, y, bytes, pontos)
//   x3  = deslocamento do inimigo atual (j*8)
// =============================================================================
.type proj_update, %function
proj_update:
    // 1) recarga do disparo: se proj_cd > 0, diminui 1
    adrp x1, proj_cd
    add  x1, x1, :lo12:proj_cd
    ldr  x2, [x1]
    cbz  x2, proj_cd_ok
    sub  x2, x2, #1
    str  x2, [x1]
proj_cd_ok:

    mov  x9, #0
proj_loop:
    adrp x1, proj_status
    add  x1, x1, :lo12:proj_status
    ldr  x2, [x1, x9]
    cbz  x2, proj_next               // slot livre: pula

    // 2) anda: pos += vel
    adrp x3, proj_x
    add  x3, x3, :lo12:proj_x
    ldr  x4, [x3, x9]
    adrp x5, proj_vx
    add  x5, x5, :lo12:proj_vx
    ldr  x6, [x5, x9]
    add  x4, x4, x6
    str  x4, [x3, x9]                // x4 = novo x

    adrp x3, proj_y
    add  x3, x3, :lo12:proj_y
    ldr  x7, [x3, x9]
    adrp x5, proj_vy
    add  x5, x5, :lo12:proj_vy
    ldr  x6, [x5, x9]
    add  x7, x7, x6
    str  x7, [x3, x9]                // x7 = novo y

    // 3) vida: quando chega a zero o tiro some
    adrp x3, proj_life
    add  x3, x3, :lo12:proj_life
    ldr  x6, [x3, x9]
    subs x6, x6, #1                  // "subs" = sub que também liga as flags
    str  x6, [x3, x9]
    b.le proj_kill                   // vida <= 0

    // 4) saiu do mapa?  Truque: comparação SEM sinal (b.hs).
    //    Um número negativo, visto sem sinal, é gigante, então um único
    //    teste pega "menor que 0" e "maior que o limite" de uma vez.
    mov  x6, #((SUP_WORLD_LIM+1)*FP_ONE)
    cmp  x4, x6
    b.hs proj_kill
    cmp  x7, x6
    b.hs proj_kill

    // 5) colisão com inimigos
    adrp x11, enemy_table
    add  x11, x11, :lo12:enemy_table
    mov  x10, #4                     // 4 tipos de inimigo
proj_type_loop:
    ldp  x12, x13, [x11]             // ldp = carrega 2 registradores de uma vez
    ldp  x14, x15, [x11, #16]
    ldp  x16, x17, [x11, #32]
    mov  x3, #0
proj_enemy_loop:
    cmp  x3, x16
    b.ge proj_type_next
    ldr  x5, [x12, x3]               // status do inimigo
    cbz  x5, proj_enemy_next

    ldr  x5, [x14, x3]               // x do inimigo (em tiles)
    lsl  x5, x5, #8                  // tile -> ponto fixo
    add  x5, x5, #128                //  + meio tile = centro
    subs x5, x4, x5                  // distância em x
    cneg x5, x5, mi                  // valor absoluto
    cmp  x5, #PROJ_HIT
    b.ge proj_enemy_next

    ldr  x5, [x15, x3]               // mesma coisa no eixo y
    lsl  x5, x5, #8
    add  x5, x5, #128
    subs x5, x7, x5
    cneg x5, x5, mi
    cmp  x5, #PROJ_HIT
    b.ge proj_enemy_next

    // acertou: tira vida (sem deixar ficar negativa)
    ldr  x5, [x13, x3]
    sub  x5, x5, #PROJ_DAMAGE
    cmp  x5, #0
    csel x5, xzr, x5, lt
    str  x5, [x13, x3]
    cbnz x5, proj_kill               // inimigo sobreviveu: só some o tiro

    // inimigo morreu
    str  xzr, [x12, x3]
    adrp x5, kill_count
    add  x5, x5, :lo12:kill_count
    ldr  x6, [x5]
    add  x6, x6, #1
    str  x6, [x5]
    adrp x5, score
    add  x5, x5, :lo12:score
    ldr  x6, [x5]
    add  x6, x6, x17
    str  x6, [x5]
    b    proj_kill

proj_enemy_next:
    add  x3, x3, #8
    b    proj_enemy_loop
proj_type_next:
    add  x11, x11, #48               // próxima linha da tabela
    subs x10, x10, #1
    b.ne proj_type_loop
    b    proj_next

proj_kill:
    adrp x1, proj_status
    add  x1, x1, :lo12:proj_status
    str  xzr, [x1, x9]
proj_next:
    add  x9, x9, #8
    cmp  x9, #PROJ_BYTES
    b.lt proj_loop
    ret


// =============================================================================
// game_place_base(x0 = tile x, x1 = tile y)          (NOVO - fase pré-jogo)
// =============================================================================
.type game_place_base, %function
game_place_base:
    adrp x2, base_status
    add  x2, x2, :lo12:base_status
    ldr  x3, [x2]
    cbnz x3, place_base_end          // já tem base: ignora

    // limita a posição entre BASE_MIN e BASE_MAX
    // csel = "conditional select": escolhe um de dois valores conforme as flags
    mov  x4, #BASE_MIN
    cmp  x0, x4
    csel x0, x4, x0, lt
    cmp  x1, x4
    csel x1, x4, x1, lt
    mov  x4, #BASE_MAX
    cmp  x0, x4
    csel x0, x4, x0, gt
    cmp  x1, x4
    csel x1, x4, x1, gt

    adrp x4, base_x
    add  x4, x4, :lo12:base_x
    str  x0, [x4]
    adrp x4, base_y
    add  x4, x4, :lo12:base_y
    str  x1, [x4]
    adrp x4, base_health
    add  x4, x4, :lo12:base_health
    mov  x5, #BASE_HEALTH
    str  x5, [x4]

    // o jogador começa em cima da base
    adrp x4, player_x
    add  x4, x4, :lo12:player_x
    str  x0, [x4]
    adrp x4, player_y
    add  x4, x4, :lo12:player_y
    str  x1, [x4]
    lsl  x5, x0, #8                  // tile * 256
    add  x5, x5, #128                // + meio tile
    adrp x4, player_fx
    add  x4, x4, :lo12:player_fx
    str  x5, [x4]
    lsl  x5, x1, #8
    add  x5, x5, #128
    adrp x4, player_fy
    add  x4, x4, :lo12:player_fy
    str  x5, [x4]

    // por último liga a base: a partida começa no próximo tick
    mov  x3, #1
    str  x3, [x2]
place_base_end:
    ret


// =============================================================================
// game_move_player(x0 = vx, x1 = vy)                 (NOVO - joystick esquerdo)
// vx/vy em ponto fixo por tick (já multiplicados pela força do joystick).
// =============================================================================
.type game_move_player, %function
game_move_player:
    adrp x2, game_over
    add  x2, x2, :lo12:game_over
    ldr  x2, [x2]
    cbnz x2, move_end
    adrp x2, base_status
    add  x2, x2, :lo12:base_status
    ldr  x2, [x2]
    cbz  x2, move_end

    // ---- eixo x ----
    adrp x2, player_fx
    add  x2, x2, :lo12:player_fx
    ldr  x3, [x2]
    add  x3, x3, x0
    mov  x4, #(INF_PLAYER_LIM*FP_ONE)          // início do tile 5
    cmp  x3, x4
    csel x3, x4, x3, lt
    mov  x4, #(SUP_PLAYER_LIM*FP_ONE+255)      // fim do tile 35
    cmp  x3, x4
    csel x3, x4, x3, gt
    str  x3, [x2]
    asr  x3, x3, #8                  // ponto fixo -> tile (divide por 256)
    adrp x2, player_x
    add  x2, x2, :lo12:player_x
    str  x3, [x2]

    // ---- eixo y ----
    adrp x2, player_fy
    add  x2, x2, :lo12:player_fy
    ldr  x3, [x2]
    add  x3, x3, x1
    mov  x4, #(INF_PLAYER_LIM*FP_ONE)
    cmp  x3, x4
    csel x3, x4, x3, lt
    mov  x4, #(SUP_PLAYER_LIM*FP_ONE+255)
    cmp  x3, x4
    csel x3, x4, x3, gt
    str  x3, [x2]
    asr  x3, x3, #8
    adrp x2, player_y
    add  x2, x2, :lo12:player_y
    str  x3, [x2]
move_end:
    ret


// =============================================================================
// game_fire(x0 = vx, x1 = vy)                        (NOVO - joystick direito)
// Cria um projétil na posição do jogador, se a recarga permitir.
// =============================================================================
.type game_fire, %function
game_fire:
    adrp x2, game_over
    add  x2, x2, :lo12:game_over
    ldr  x2, [x2]
    cbnz x2, fire_end
    adrp x2, base_status
    add  x2, x2, :lo12:base_status
    ldr  x2, [x2]
    cbz  x2, fire_end

    orr  x2, x0, x1                  // velocidade (0,0)? não atira
    cbz  x2, fire_end

    adrp x2, proj_cd
    add  x2, x2, :lo12:proj_cd
    ldr  x3, [x2]
    cbnz x3, fire_end                // ainda recarregando

    // procura um slot livre
    adrp x4, proj_status
    add  x4, x4, :lo12:proj_status
    mov  x5, #-8
fire_find_slot:
    add  x5, x5, #8
    cmp  x5, #PROJ_BYTES
    b.ge fire_end                    // todos ocupados
    ldr  x6, [x4, x5]
    cbnz x6, fire_find_slot

    mov  x6, #1
    str  x6, [x4, x5]                // proj_status[i] = 1

    adrp x6, player_fx
    add  x6, x6, :lo12:player_fx
    ldr  x6, [x6]
    adrp x7, proj_x
    add  x7, x7, :lo12:proj_x
    str  x6, [x7, x5]

    adrp x6, player_fy
    add  x6, x6, :lo12:player_fy
    ldr  x6, [x6]
    adrp x7, proj_y
    add  x7, x7, :lo12:proj_y
    str  x6, [x7, x5]

    adrp x7, proj_vx
    add  x7, x7, :lo12:proj_vx
    str  x0, [x7, x5]
    adrp x7, proj_vy
    add  x7, x7, :lo12:proj_vy
    str  x1, [x7, x5]

    adrp x7, proj_life
    add  x7, x7, :lo12:proj_life
    mov  x6, #PROJ_LIFE
    str  x6, [x7, x5]

    mov  x3, #PROJ_CD
    str  x3, [x2]                    // proj_cd = PROJ_CD
fire_end:
    ret


// =============================================================================
// game_build(x0 = tipo, x1 = tile x, x2 = tile y)    (NOVO - arrastar botão)
//   tipo 0 = torre1, 1 = torre2, 2 = torre3, 3 = muro
// É o código antigo de build_tower1/2/3 e build_wall, mas usando o tile onde
// o dedo soltou em vez da posição do jogador.
// =============================================================================

// As 3 torres tinham código idêntico, mudando só os nomes. Uma macro gera
// as 3 cópias: \n vira 1, 2 ou 3, e "\()" separa o número do resto do nome.
// Na entrada: x3 = tile x, x4 = tile y (já validados).
.macro CONSTROI_TORRE n, PRECO, DESBLOQUEIO, VIDA, RECARGA, BYTES
    adrp x1, score
    add  x1, x1, :lo12:score
    ldr  x2, [x1]                    // x2 = pontos atuais

    adrp x5, tower\n\()_unlock
    add  x5, x5, :lo12:tower\n\()_unlock
    ldr  x6, [x5]
    cbnz x6, 1f                      // já desbloqueada

    // CORRIGIDO: só desbloqueia se der para pagar desbloqueio + preço juntos.
    // Antes, com 100 pontos, a torre 1 cobrava os 100 do desbloqueio e
    // depois não sobrava para o preço (35): gastava tudo e não aparecia nada.
    cmp  x2, #(\DESBLOQUEIO + \PRECO)
    b.lt build_end
    sub  x2, x2, #\DESBLOQUEIO
    str  x2, [x1]
    mov  x6, #1
    str  x6, [x5]
1:
    cmp  x2, #\PRECO
    b.lt build_end

    adrp x5, tower\n\()_status
    add  x5, x5, :lo12:tower\n\()_status
    mov  x15, #-8
2:  add  x15, x15, #8                // procura slot livre
    cmp  x15, #\BYTES
    b.ge build_end
    ldr  x6, [x5, x15]
    cbnz x6, 2b
    mov  x6, #1
    str  x6, [x5, x15]

    adrp x5, tower\n\()_x
    add  x5, x5, :lo12:tower\n\()_x
    str  x3, [x5, x15]
    adrp x5, tower\n\()_y
    add  x5, x5, :lo12:tower\n\()_y
    str  x4, [x5, x15]
    adrp x5, tower\n\()_health
    add  x5, x5, :lo12:tower\n\()_health
    mov  x6, #\VIDA
    str  x6, [x5, x15]
    adrp x5, tower\n\()_attack_cd
    add  x5, x5, :lo12:tower\n\()_attack_cd
    mov  x6, #\RECARGA
    str  x6, [x5, x15]

    sub  x2, x2, #\PRECO
    str  x2, [x1]
    b    build_end
.endm

.type game_build, %function
game_build:
    stp  x29, x30, [sp, #-16]!       // vamos chamar something_in_x_y
    mov  x29, sp

    adrp x5, game_over
    add  x5, x5, :lo12:game_over
    ldr  x5, [x5]
    cbnz x5, build_end
    adrp x5, base_status
    add  x5, x5, :lo12:base_status
    ldr  x5, [x5]
    cbz  x5, build_end

    cmp  x1, #SUP_WORLD_LIM          // fora do mapa? (sem sinal: pega negativos)
    b.hi build_end
    cmp  x2, #SUP_WORLD_LIM
    b.hi build_end

    mov  x3, x1                      // something_in_x_y espera x3 = x, x4 = y
    mov  x4, x2
    mov  x7, x0                      // guarda o tipo (a função não mexe em x7)

    adrp x5, base_x                  // não pode construir em cima da base
    add  x5, x5, :lo12:base_x
    ldr  x5, [x5]
    cmp  x3, x5
    b.ne build_not_base
    adrp x5, base_y
    add  x5, x5, :lo12:base_y
    ldr  x5, [x5]
    cmp  x4, x5
    b.eq build_end
build_not_base:

    bl   something_in_x_y            // já tem construção nesse tile?
    cbnz x14, build_end

    cmp  x7, #0
    b.eq build_tower1
    cmp  x7, #1
    b.eq build_tower2
    cmp  x7, #2
    b.eq build_tower3
    cmp  x7, #3
    b.eq build_wall
    b    build_end

build_tower1:
    CONSTROI_TORRE 1, TOWER1_PRICE, TOWER1_UNLOCK_PRICE, TOWER1_HEALTH, TOWER1_ATTACK_CD, TOWER1_BYTES
build_tower2:
    CONSTROI_TORRE 2, TOWER2_PRICE, TOWER2_UNLOCK_PRICE, TOWER2_HEALTH, TOWER2_ATTACK_CD, TOWER2_BYTES
build_tower3:
    CONSTROI_TORRE 3, TOWER3_PRICE, TOWER3_UNLOCK_PRICE, TOWER3_HEALTH, TOWER3_ATTACK_CD, TOWER3_BYTES

build_wall:
    adrp x1, score
    add  x1, x1, :lo12:score
    ldr  x2, [x1]
    cmp  x2, #WALL_PRICE
    b.lt build_end

    adrp x5, wall_status
    add  x5, x5, :lo12:wall_status
    mov  x15, #-8
wall_find_slot:
    add  x15, x15, #8
    cmp  x15, #WALL_BYTES
    b.ge build_end
    ldr  x6, [x5, x15]
    cbnz x6, wall_find_slot
    mov  x6, #1
    str  x6, [x5, x15]

    adrp x5, wall_x
    add  x5, x5, :lo12:wall_x
    str  x3, [x5, x15]
    adrp x5, wall_y
    add  x5, x5, :lo12:wall_y
    str  x4, [x5, x15]
    adrp x5, wall_health
    add  x5, x5, :lo12:wall_health
    mov  x6, #WALL_HEALTH
    str  x6, [x5, x15]

    sub  x2, x2, #WALL_PRICE
    str  x2, [x1]

build_end:
    ldp  x29, x30, [sp], #16
    ret


// =============================================================================
// game_sell(x0 = tile x, x1 = tile y)                (NOVO - a "pá")
// Mesmo código do antigo sell_build: devolve metade do preço.
// =============================================================================
.type game_sell, %function
game_sell:
    stp  x29, x30, [sp, #-16]!
    mov  x29, sp

    adrp x5, game_over
    add  x5, x5, :lo12:game_over
    ldr  x5, [x5]
    cbnz x5, sell_end
    adrp x5, base_status
    add  x5, x5, :lo12:base_status
    ldr  x5, [x5]
    cbz  x5, sell_end

    mov  x3, x0
    mov  x4, x1
    bl   something_in_x_y            // x14=1 se achou; x5=vetor de status,
    cbz  x14, sell_end               // x10=índice, x11=valor de revenda

    str  xzr, [x5, x10]              // destrói a construção
    adrp x5, score
    add  x5, x5, :lo12:score
    ldr  x1, [x5]
    add  x1, x1, x11
    str  x1, [x5]
sell_end:
    ldp  x29, x30, [sp], #16
    ret

.type something_in_x_y, %function
something_in_x_y:
    mov x14, #0

    adrp x1, wall_x
    add x1, x1, :lo12:wall_x
    
    adrp x2, wall_y
    add x2, x2, :lo12:wall_y

    adrp x5, wall_status
    add x5, x5, :lo12:wall_status

    mov x10, #-8
    any_wall_in:
        add x10, x10, #8
        cmp x10, #WALL_BYTES
        b.ge end_any_wall_in

        ldr x6, [x1, x10]
        cmp x6, x3
        b.ne any_wall_in

        ldr x6, [x2, x10]
        cmp x6, x4
        b.ne any_wall_in
        
        ldr x6, [x5, x10]
        cbz x6, any_wall_in

        mov x11, #WALL_PRICE
        lsr x11, x11, #1
        b something_placed
    end_any_wall_in:

    adrp x1, tower1_x
    add x1, x1, :lo12:tower1_x
    
    adrp x2, tower1_y
    add x2, x2, :lo12:tower1_y

    adrp x5, tower1_status
    add x5, x5, :lo12:tower1_status

    mov x10, #-8
    any_tower1_in:
        add x10, x10, #8
        cmp x10, #TOWER1_BYTES
        b.ge end_any_tower1_in

        ldr x6, [x1, x10]
        cmp x6, x3
        b.ne any_tower1_in

        ldr x6, [x2, x10]
        cmp x6, x4
        b.ne any_tower1_in

        ldr x6, [x5, x10]
        cbz x6, any_tower1_in

        mov x11, #TOWER1_PRICE
        lsr x11, x11, #1
        b something_placed
    end_any_tower1_in:

    adrp x1, tower2_x
    add x1, x1, :lo12:tower2_x
    
    adrp x2, tower2_y
    add x2, x2, :lo12:tower2_y

    adrp x5, tower2_status
    add x5, x5, :lo12:tower2_status

    mov x10, #-8
    any_tower2_in:
        add x10, x10, #8
        cmp x10, #TOWER2_BYTES
        b.ge end_any_tower2_in

        ldr x6, [x1, x10]
        cmp x6, x3
        b.ne any_tower2_in

        ldr x6, [x2, x10]
        cmp x6, x4
        b.ne any_tower2_in

        ldr x6, [x5, x10]
        cbz x6, any_tower2_in
        
        mov x11, #TOWER2_PRICE
        lsr x11, x11, #1
        b something_placed
    end_any_tower2_in:

    adrp x1, tower3_x
    add x1, x1, :lo12:tower3_x
    
    adrp x2, tower3_y
    add x2, x2, :lo12:tower3_y

    adrp x5, tower3_status
    add x5, x5, :lo12:tower3_status

    mov x10, #-8
    any_tower3_in:
        add x10, x10, #8
        cmp x10, #TOWER3_BYTES
        b.ge end_something_in_x_y

        ldr x6, [x1, x10]
        cmp x6, x3
        b.ne any_tower3_in

        ldr x6, [x2, x10]
        cmp x6, x4
        b.ne any_tower3_in

        ldr x6, [x5, x10]
        cbz x6, any_tower3_in

        mov x11, #TOWER3_PRICE
        lsr x11, x11, #1
        b something_placed
    end_any_tower3_in:
    
    something_placed:
        mov x14, #1
    
    end_something_in_x_y:
        ret


// -----------------------------------------------------------------------------------------------------------
// EOF

// Avisa o linker que a pilha não precisa ser executável
.section .note.GNU-stack,"",%progbits
