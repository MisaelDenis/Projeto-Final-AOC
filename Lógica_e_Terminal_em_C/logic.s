// Declaracao das funcoes
.global game_input
.global game_init
.global game_update

// Declaracao das variaveis na memoria
.global player_x
.global player_y
.global player_health

.global current_weapon
.global aim_dx
.global aim_dy

.global spell_attack_cd

.global spell1_x
.global spell1_y
.global spell1_status
.global spell1_range_effect
.global spell1_bytes

.global spell2_x
.global spell2_y
.global spell2_status
.global spell2_bytes

.global base_x
.global base_y
.global base_health
.global base_status

.global score
.global game_over
.global kill_count
.global day_time
.global night_time

.global tower1_x
.global tower1_y
.global tower1_health
.global tower1_price
.global tower1_unlock_price
.global tower1_unlock
.global tower1_status

.global tower2_x
.global tower2_y
.global tower2_health
.global tower2_price
.global tower2_unlock_price
.global tower2_unlock
.global tower2_status

.global tower3_x
.global tower3_y
.global tower3_health
.global tower3_price
.global tower3_unlock_price
.global tower3_unlock
.global tower3_status

.global wall_x
.global wall_y
.global wall_health
.global wall_price
.global wall_status

.global zombie_x
.global zombie_y
.global zombie_health
.global zombie_status

.global nuke_x
.global nuke_y
.global nuke_despawn_cd
.global nuke_status

.global chaser1_y
.global chaser1_x
.global chaser1_health
.global chaser1_status

.global flyer1_y
.global flyer1_x
.global flyer1_health
.global flyer1_status

.global tank1_y
.global tank1_x
.global tank1_health
.global tank1_status

// exclusivo terminal.c
.global inf_world_lim
.global sup_world_lim
.global inf_player_lim
.global sup_player_lim
.global max_player_health
.global max_base_health
.global max_spell1_attack_cd
.global tower1_range
.global tower2_range
.global tower3_range
.global tower1_bytes
.global tower2_bytes
.global tower3_bytes
.global wall_bytes
.global zombie_bytes
.global chaser1_bytes
.global flyer1_bytes
.global tank1_bytes

// Constantes
.equ INF_WORLD_LIM, 0
.equ SUP_WORLD_LIM, 40

.equ INF_PLAYER_LIM, 5
.equ SUP_PLAYER_LIM, 35

.equ DAY_TIME, 4000
.equ NIGHT_TIME, 3000
.equ INITIAL_SCORE, 150
.equ INFINITE, 999

.equ BASE_X, 20
.equ BASE_Y, 20
.equ BASE_HEALTH, 200

.equ PLAYER_HEALTH, 100
.equ PLAYER_HEALTH_REGEN_TIME, 100
.equ PLAYER_HEALTH_REGEN, 10
.equ SPLAYER_X, 20
.equ SPLAYER_Y, 18

.equ SPELL1_DAMAGE, 200
.equ SPELL1_RANGE, 4
.equ SPELL1_ATTACK_CD, 35
.equ SPELL1_SPEED, 3
.equ SPELL1_BYTES, 200
.equ SPELL1_RANGE_EFFECT, 2

.equ SPELL2_DAMAGE, 20
.equ SPELL2_ATTACK_CD, 5
.equ SPELL2_SPEED, 2
.equ SPELL2_BYTES, 160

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
.equ ZOMBIE_SCORE, 3
.equ ZOMBIE_BYTES, 1600

.equ NUKE_DESPAWN_CD, 120

.equ CHASER1_HEALTH, 210
.equ CHASER1_SPEED, 10
.equ CHASER1_ATTACK_CD, 80
.equ CHASER1_DAMAGE, 40
.equ CHASER1_AGGRO, 31 // 'player aggro'
.equ CHASER1_SCORE, 5
.equ CHASER1_BYTES, 120

.equ FLYER1_HEALTH, 80
.equ FLYER1_SPEED, 25
.equ FLYER1_ATTACK_CD, 60
.equ FLYER1_DAMAGE, 30
.equ FLYER1_AGGRO, 3 // 'player aggro'
.equ FLYER1_SCORE, 8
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
player_health: .quad PLAYER_HEALTH

day_time: .quad DAY_TIME

base_x: .quad BASE_X
base_y: .quad BASE_Y
base_health: .quad BASE_HEALTH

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
nuke_spawn_cds: .quad 1000, 1500, 1600, 1650, 1750, 2000, 2200, 2500, 3000, 3200

inf_world_lim: .quad INF_WORLD_LIM
sup_world_lim: .quad SUP_WORLD_LIM
inf_player_lim: .quad INF_PLAYER_LIM
sup_player_lim: .quad SUP_PLAYER_LIM
night_time: .quad NIGHT_TIME

max_player_health: .quad PLAYER_HEALTH
max_base_health: .quad BASE_HEALTH

max_spell1_attack_cd: .quad SPELL1_ATTACK_CD
spell1_range_effect: .quad SPELL1_RANGE_EFFECT
spell1_bytes: .quad SPELL1_BYTES
max_spell2_attack_cd: .quad SPELL2_ATTACK_CD
spell2_bytes: .quad SPELL2_BYTES

tower1_range: .quad TOWER1_RANGE
tower1_bytes: .quad TOWER1_BYTES
tower1_price: .quad TOWER1_PRICE
tower1_unlock_price: .quad TOWER1_UNLOCK_PRICE
tower2_range: .quad TOWER2_RANGE
tower2_bytes: .quad TOWER2_BYTES
tower2_price: .quad TOWER2_PRICE
tower2_unlock_price: .quad TOWER2_UNLOCK_PRICE
tower3_range: .quad TOWER3_RANGE
tower3_bytes: .quad TOWER3_BYTES
tower3_price: .quad TOWER3_PRICE
tower3_unlock_price: .quad TOWER3_UNLOCK_PRICE
wall_bytes: .quad WALL_BYTES
wall_price: .quad WALL_PRICE

zombie_bytes: .quad ZOMBIE_BYTES
chaser1_bytes: .quad CHASER1_BYTES
flyer1_bytes: .quad FLYER1_BYTES
tank1_bytes: .quad TANK1_BYTES

.section .bss
.align 3
player_health_regen: .space 8
current_weapon: .space 8
aim_dx: .space 8
aim_dy: .space 8

spell_attack_cd: .space 8

spell1_x: .space SPELL1_BYTES
spell1_y: .space SPELL1_BYTES
spell1_speed: .space SPELL1_BYTES
spell1_target_type: .space SPELL1_BYTES
spell1_target_index: .space SPELL1_BYTES
spell1_status: .space SPELL1_BYTES

spell2_x: .space SPELL2_BYTES
spell2_y: .space SPELL2_BYTES
spell2_dx: .space SPELL2_BYTES
spell2_dy: .space SPELL2_BYTES
spell2_speed: .space SPELL2_BYTES
spell2_status: .space SPELL2_BYTES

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
    
    adrp x1, spell_attack_cd
    add x1, x1, :lo12:spell_attack_cd
    str xzr, [x1]
    
    mov x0, #0
    spell1_reset_loop:
        adrp x1, spell1_status
        add x1, x1, :lo12:spell1_status
        str xzr, [x1, x0]
        
        add x0, x0, #8
        cmp x0, #SPELL1_BYTES
        b.lt spell1_reset_loop

    mov x0, #0
    spell2_reset_loop:
        adrp x1, spell2_status
        add x1, x1, :lo12:spell2_status
        str xzr, [x1, x0]
        
        add x0, x0, #8
        cmp x0, #SPELL2_BYTES
        b.lt spell2_reset_loop
    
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

    adrp x0, current_weapon
    add x0, x0, :lo12:current_weapon
    str xzr, [x0]

    adrp x0, aim_dx
    add x0, x0, :lo12:aim_dx
    str xzr, [x0]
    
    adrp x0, aim_dy
    add x0, x0, :lo12:aim_dy
    mov x1, #-1
    str x1, [x0]
    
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
    mov x1, #1500
    str x1, [x0]

    adrp x0, nuke_despawn_cd
    add x0, x0, :lo12:nuke_despawn_cd
    str xzr, [x0]

    // Base Reset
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



game_update:
    stp x19, x20, [sp, #-16]!
    stp x21, x22, [sp, #-16]!

    adrp x2, game_over
    add x2, x2, :lo12:game_over
    ldr x3, [x2]
    cbnz x3, end_update

    adrp x2, day_time
    add x2, x2, :lo12:day_time
    ldr x3, [x2]
    cbnz x3, same_day
    mov x3, #DAY_TIME
    str x3, [x2]

    same_day:
    sub x3, x3, #1
    str x3, [x2]

    spell_load:
    adrp x1, spell_attack_cd
    add  x1, x1, :lo12:spell_attack_cd
    ldr  x2, [x1]

    cbz  x2, spell1_update
    sub  x2, x2, #1
    str  x2, [x1]

    spell1_update:
        mov x19, #0
    spell1_loop:
        adrp x1, spell1_status
        add  x1, x1, :lo12:spell1_status
        ldr  x2, [x1, x19]
        cbz  x2, spell1_next

        adrp x10, spell1_target_type
        add  x10, x10, :lo12:spell1_target_type
        ldr  x10, [x10, x19]

        adrp x11, spell1_target_index
        add  x11, x11, :lo12:spell1_target_index
        ldr  x11, [x11, x19]

        cbnz x10, spell1_check_flyer1

        adrp x12, zombie_status
        add  x12, x12, :lo12:zombie_status
        adrp x13, zombie_health
        add  x13, x13, :lo12:zombie_health
        adrp x14, zombie_x
        add  x14, x14, :lo12:zombie_x
        adrp x15, zombie_y
        add  x15, x15, :lo12:zombie_y
        mov  x6, #ZOMBIE_SCORE

        b spell1_check_alive

        spell1_check_flyer1:
            cmp  x10, #1
            b.ne spell1_check_chaser1

            adrp x12, flyer1_status
            add  x12, x12, :lo12:flyer1_status
            adrp x13, flyer1_health
            add  x13, x13, :lo12:flyer1_health
            adrp x14, flyer1_x
            add  x14, x14, :lo12:flyer1_x
            adrp x15, flyer1_y
            add  x15, x15, :lo12:flyer1_y
            mov  x6, #FLYER1_SCORE

            b spell1_check_alive
            
        spell1_check_chaser1:
            cmp x10, #2
            b.ne spell1_check_tank1

            adrp x12, chaser1_status
            add  x12, x12, :lo12:chaser1_status
            adrp x13, chaser1_health
            add  x13, x13, :lo12:chaser1_health
            adrp x14, chaser1_x
            add  x14, x14, :lo12:chaser1_x
            adrp x15, chaser1_y
            add  x15, x15, :lo12:chaser1_y
            mov  x6, #CHASER1_SCORE

            b spell1_check_alive
            
        spell1_check_tank1:
            adrp x12, tank1_status
            add  x12, x12, :lo12:tank1_status
            adrp x13, tank1_health
            add  x13, x13, :lo12:tank1_health
            adrp x14, tank1_x
            add  x14, x14, :lo12:tank1_x
            adrp x15, tank1_y
            add  x15, x15, :lo12:tank1_y
            mov  x6, #TANK1_SCORE

            b spell1_check_alive

        spell1_check_alive:
            ldr  x2, [x12, x11]
            cbnz x2, spell1_check_speed
            adrp x1, spell1_status
            add  x1, x1, :lo12:spell1_status
            str  xzr, [x1, x19]
            b spell1_next

        spell1_check_speed:
            adrp x1, spell1_speed
            add  x1, x1, :lo12:spell1_speed
            ldr  x2, [x1, x19]
            cbz  x2, spell1_move
            sub  x2, x2, #1
            str  x2, [x1, x19]
            b spell1_next

        spell1_move:
            mov  x2, #SPELL1_SPEED
            str  x2, [x1, x19]

            ldr  x4, [x14, x11]         // target_x
            ldr  x5, [x15, x11]         // target_y

            adrp x7, spell1_x
            add  x7, x7, :lo12:spell1_x
            ldr  x2, [x7, x19]

            adrp x8, spell1_y
            add  x8, x8, :lo12:spell1_y
            ldr  x3, [x8, x19]

            subs x9, x4, x2
            cset x0, ne
            cneg x0, x0, lt
            add  x2, x2, x0
            str  x2, [x7, x19]

            subs x9, x5, x3
            cset x0, ne
            cneg x0, x0, lt
            add  x3, x3, x0
            str  x3, [x8, x19]

            cmp  x2, x4
            b.ne spell1_next
            cmp  x3, x5
            b.ne spell1_next

            adrp x1, spell1_status
            add  x1, x1, :lo12:spell1_status
            str  xzr, [x1, x19]              

            ldr  x2, [x13, x11]
            sub  x2, x2, #SPELL1_DAMAGE
            cmp  x2, #0
            csel x2, xzr, x2, lt
            str  x2, [x13, x11]
            cbnz x2, start_spell1_effect_loop

            str  xzr, [x12, x11]

            adrp x2, kill_count
            add  x2, x2, :lo12:kill_count
            ldr  x3, [x2]
            add  x3, x3, #1
            str  x3, [x2]

            adrp x2, score
            add  x2, x2, :lo12:score
            ldr  x3, [x2]
            add  x3, x3, x6
            str  x3, [x2]

            start_spell1_effect_loop:
            ldr  x12, [x14, x11] // target_x
            ldr  x13, [x15, x11] // target_y
            
            mov x11, #0
            spell1_effect_loop:
                cbnz x11, end_spell1_effect_zombie_load
                spell1_effect_zombie_load:
                    adrp x1, zombie_x
                    add x1, x1, :lo12:zombie_x
                    
                    adrp x2, zombie_y
                    add x2, x2, :lo12:zombie_y

                    adrp x3, zombie_health
                    add x3, x3, :lo12:zombie_health

                    adrp x4, zombie_status
                    add x4, x4, :lo12:zombie_status

                    mov x5, #ZOMBIE_BYTES
                    mov x6, #ZOMBIE_SCORE
                end_spell1_effect_zombie_load:

                cmp x11, #1
                b.ne end_spell1_effect_flyer1_load
                spell1_effect_flyer1_load:
                    adrp x1, flyer1_x
                    add x1, x1, :lo12:flyer1_x
                    
                    adrp x2, flyer1_y
                    add x2, x2, :lo12:flyer1_y

                    adrp x3, flyer1_health
                    add x3, x3, :lo12:flyer1_health

                    adrp x4, flyer1_status
                    add x4, x4, :lo12:flyer1_status

                    mov x5, #FLYER1_BYTES
                    mov x6, #FLYER1_SCORE
                end_spell1_effect_flyer1_load:

                cmp x11, #2
                b.ne end_spell1_effect_chaser1_load
                spell1_effect_chaser1_load:
                    adrp x1, chaser1_x
                    add x1, x1, :lo12:chaser1_x
                    
                    adrp x2, chaser1_y
                    add x2, x2, :lo12:chaser1_y

                    adrp x3, chaser1_health
                    add x3, x3, :lo12:chaser1_health

                    adrp x4, chaser1_status
                    add x4, x4, :lo12:chaser1_status

                    mov x5, #CHASER1_BYTES
                    mov x6, #CHASER1_SCORE
                end_spell1_effect_chaser1_load:

                cmp x11, #3
                b.ne end_spell1_effect_tank1_load
                spell1_effect_tank1_load:
                    adrp x1, tank1_x
                    add x1, x1, :lo12:tank1_x
                    
                    adrp x2, tank1_y
                    add x2, x2, :lo12:tank1_y

                    adrp x3, tank1_health
                    add x3, x3, :lo12:tank1_health

                    adrp x4, tank1_status
                    add x4, x4, :lo12:tank1_status

                    mov x5, #TANK1_BYTES
                    mov x6, #TANK1_SCORE
                end_spell1_effect_tank1_load:

                mov x10, #-8
                spell1_enemy_effect_loop:
                    add x10, x10, #8
                    cmp x10, x5
                    b.ge end_spell1_enemy_effect_loop

                    ldr x7, [x4, x10]
                    cbz x7, spell1_enemy_effect_loop

                    ldr x7, [x1, x10]
                    subs x7, x7, x12
                    cneg x7, x7, lt
                    cmp x7, #SPELL1_RANGE_EFFECT
                    b.gt spell1_enemy_effect_loop

                    ldr x7, [x2, x10]
                    subs x7, x7, x13
                    cneg x7, x7, lt
                    cmp x7, #SPELL1_RANGE_EFFECT
                    b.gt spell1_enemy_effect_loop

                    ldr x7, [x3, x10]
                    mov x8, #(SPELL1_DAMAGE/5)
                    lsl x8, x8, #1
                    subs x7, x7, x8
                    cmp x7, #0
                    csel x7, xzr, x7, lt
                    str x7, [x3, x10]

                    cbnz x7, spell1_enemy_effect_loop
                    str xzr, [x4, x10]

                    adrp x8, kill_count
                    add  x8, x8, :lo12:kill_count
                    ldr  x7, [x8]
                    add  x7, x7, #1
                    str  x7, [x8]

                    adrp x7, score
                    add  x7, x7, :lo12:score
                    ldr  x8, [x7]
                    add  x8, x8, x6
                    str  x8, [x7]
    
                    b spell1_enemy_effect_loop
                end_spell1_enemy_effect_loop:

                spell1_effect_next:
                    add x11, x11, #1
                    cmp x11, #3
                    b.le spell1_effect_loop
            end_spell1_effect_loop:

        spell1_next:
            add  x19, x19, #8
            cmp  x19, #SPELL1_BYTES
            b.lt spell1_loop
    end_spell1_update:

    spell2_update:
        adrp x1, spell2_status
        add x1, x1, :lo12:spell2_status

        adrp x2, spell2_speed
        add x2, x2, :lo12:spell2_speed

        adrp x3, spell2_x
        add x3, x3, :lo12:spell2_x

        adrp x4, spell2_y
        add x4, x4, :lo12:spell2_y

        adrp x5, spell2_dx
        add x5, x5, :lo12:spell2_dx

        adrp x6, spell2_dy
        add x6, x6, :lo12:spell2_dy

        mov x10, #-8
        spell2_update_loop:
            add x10, x10, #8
            cmp x10, #SPELL2_BYTES
            b.ge end_spell2_update_loop
            
            spell2_check_speed:
                ldr  x11, [x2, x10]
                cbz  x11, spell2_move
                sub  x11, x11, #1
                str  x11, [x2, x10]
                b spell2_update_loop
            spell2_move:
                mov x11, #SPELL2_SPEED
                str x11, [x2, x10]

                ldr x11, [x3, x10]
                ldr x12, [x5, x10]
                add x11, x11, x12
                str x11, [x3, x10]
                cmp x11, #INF_PLAYER_LIM
                b.le spell2_disable
                cmp x11, #SUP_PLAYER_LIM
                b.ge spell2_disable

                ldr x12, [x4, x10]
                ldr x13, [x6, x10]
                add x12, x12, x13
                str x12, [x4, x10]
                cmp x12, #INF_PLAYER_LIM
                b.le spell2_disable
                cmp x12, #SUP_PLAYER_LIM
                b.ge spell2_disable

            mov x19, #0
            spell2_enemy_loop:
                cbnz x19, end_spell2_chaser1_load
                spell2_chaser1_load:           
                    adrp x13, chaser1_x
                    add x13, x13, :lo12:chaser1_x
                    
                    adrp x14, chaser1_y
                    add x14, x14, :lo12:chaser1_y

                    adrp x15, chaser1_health
                    add x15, x15, :lo12:chaser1_health

                    adrp x16, chaser1_status
                    add x16, x16, :lo12:chaser1_status
                    
                    mov x17, #CHASER1_SCORE
                    mov x18, #CHASER1_BYTES
                end_spell2_chaser1_load:

                cmp x19, #1
                b.ne end_spell2_tank1_load
                spell2_tank1_load:
                    adrp x13, tank1_x
                    add x13, x13, :lo12:tank1_x
                    
                    adrp x14, tank1_y
                    add x14, x14, :lo12:tank1_y

                    adrp x15, tank1_health
                    add x15, x15, :lo12:tank1_health

                    adrp x16, tank1_status
                    add x16, x16, :lo12:tank1_status
                    
                    mov x17, #TANK1_SCORE
                    mov x18, #TANK1_BYTES
                end_spell2_tank1_load:
                
                cmp x19, #2
                b.ne end_spell2_flyer1_load
                spell2_flyer1_load:
                    adrp x13, flyer1_x
                    add x13, x13, :lo12:flyer1_x
                    
                    adrp x14, flyer1_y
                    add x14, x14, :lo12:flyer1_y

                    adrp x15, flyer1_health
                    add x15, x15, :lo12:flyer1_health

                    adrp x16, flyer1_status
                    add x16, x16, :lo12:flyer1_status
                    
                    mov x17, #FLYER1_SCORE
                    mov x18, #FLYER1_BYTES
                end_spell2_flyer1_load:
                
                cmp x19, #3
                b.ne end_spell2_zombie_load
                spell2_zombie_load:
                    adrp x13, zombie_x
                    add x13, x13, :lo12:zombie_x
                    
                    adrp x14, zombie_y
                    add x14, x14, :lo12:zombie_y

                    adrp x15, zombie_health
                    add x15, x15, :lo12:zombie_health

                    adrp x16, zombie_status
                    add x16, x16, :lo12:zombie_status
                    
                    mov x17, #ZOMBIE_SCORE
                    mov x18, #ZOMBIE_BYTES
                end_spell2_zombie_load:

                mov x20, #-8
                spell2_attack_enemy_loop:
                    add x20, x20, #8
                    cmp x20, x18
                    b.ge end_spell2_attack_enemy_loop

                    ldr x21, [x16, x20]
                    cbz x21, spell2_attack_enemy_loop

                    ldr x21, [x13, x20]
                    cmp x21, x11
                    b.ne spell2_attack_enemy_loop
                    
                    ldr x21, [x14, x20]
                    cmp x21, x12
                    b.ne spell2_attack_enemy_loop

                    str xzr, [x1, x10]
                    ldr x21, [x15, x20]
                    subs x21, x21, #SPELL2_DAMAGE
                    cmp x21, #0
                    csel x21, xzr, x21, lt
                    str x21, [x15, x20]
                    cbnz x21, spell2_update_loop

                    str xzr, [x16, x20]
                    
                    adrp x21, score
                    add x21, x21, :lo12:score
                    ldr x22, [x21]
                    add x22, x22, x17
                    str x22, [x21]

                    adrp x21, kill_count
                    add x21, x21, :lo12:kill_count
                    ldr x22, [x21]
                    add x22, x22, #1
                    str x22, [x21]

                    b spell2_update_loop
                end_spell2_attack_enemy_loop:

                spell2_enemy_next:
                    add x19, x19, #1
                    cmp x19, #3
                    b.le spell2_enemy_loop
            end_spell2_enemy_loop:

            b spell2_update_loop

            spell2_disable:
                str xzr, [x1, x10]
                b spell2_update_loop
        end_spell2_update_loop:

    end_spell2_update:

    adrp x2, base_status
    add x2, x2, :lo12:base_status
    ldr x3, [x2]
    cbz x3, end_update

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
        stp x29, x30, [sp, #-16]!
        bl rand_nuke_spawn_cd
        ldp x29, x30, [sp], #16
        str x3, [x1]
        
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
        stp x29, x30, [sp, #-16]!
        bl rand_nuke_spawn_cd
        ldp x29, x30, [sp], #16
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
        stp x29, x30, [sp, #-16]!
        bl rand_nuke_spawn_cd
        ldp x29, x30, [sp], #16
        str x3, [x1]
    end_nuke_despawn_loop:

    adrp x1, nuke_spawn_cd
    add x1, x1, :lo12:nuke_spawn_cd
    ldr x2, [x1]
    cbz x2, player_regeneration

    sub x2, x2, #1
    str x2, [x1]
     
    player_regeneration:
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
                    mov x18, #ZOMBIE_ATTACK_CD
                end_zombie_attack_cd_load:

                cmp x19, #1
                b.ne end_flyer1_attack_cd_load
                flyer1_attack_cd_load:
                    adrp x16, flyer1_attack_cd
                    add x16, x16, :lo12:flyer1_attack_cd
                    ldr x17, [x16, x15]                
                    mov x18, #FLYER1_ATTACK_CD
                end_flyer1_attack_cd_load:    

                cmp x19, #2
                b.ne end_chaser1_attack_cd_load
                chaser1_attack_cd_load:
                    adrp x16, chaser1_attack_cd
                    add x16, x16, :lo12:chaser1_attack_cd
                    ldr x17, [x16, x15]                
                    mov x18, #CHASER1_ATTACK_CD
                end_chaser1_attack_cd_load:            

                cmp x19, #3
                b.ne end_tank1_attack_cd_load
                tank1_attack_cd_load:
                    adrp x16, tank1_attack_cd
                    add x16, x16, :lo12:tank1_attack_cd
                    ldr x17, [x16, x15]                
                    mov x18, #TANK1_ATTACK_CD
                end_tank1_attack_cd_load:            

                cbnz x17, enemy_next
                str x18, [x16, x15]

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
            
            cmp x19, #2
            b.eq end_tower_attack_tank1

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

            cmp x19, #2
            b.eq end_tower_attack_chaser1
            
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
        ldp x19, x20, [sp], #16
        ldp x21, x22, [sp], #16

        ret

game_input:
    adrp x2, game_over
    add x2, x2, :lo12:game_over
    
    ldr x3, [x2]
    cbnz x3, end_input
    // -----------------------------------------------------------------------------------------------------------
    // 1 - VERIFICA SE A TECLA APERTADA EH UTIL

    // Verificacao se nao eh um input requerido, sinal diferente de 0, 1, 2, 3, 4 e 5
    cmp x0, #11
    b.gt end_input // x0 greater than 6
    cmp x0, #0
    b.lt end_input // x0 less than 0

    cmp x0, #4
    b.eq build_base
    
    cmp x0, #5
    b.eq build_tower1

    cmp x0, #6
    b.eq build_wall

    cmp x0, #7
    b.eq build_tower2

    cmp x0, #8
    b.eq player_attack  

    cmp x0, #9
    b.eq build_tower3

    cmp x0, #10
    b.eq sell_build

    cmp x0, #11
    b.eq change_weapon

    b end_player_attack
    player_attack:
        adrp x1, spell_attack_cd
        add  x1, x1, :lo12:spell_attack_cd
        ldr  x2, [x1]
        cbnz x2, end_input

        adrp x2, current_weapon
        add x2, x2, :lo12:current_weapon
        ldr x2, [x2]

        cbnz x2, end_player_attack_spell1
        player_attack_spell1:
            adrp x3, player_x
            add  x3, x3, :lo12:player_x
            ldr  x3, [x3]
            adrp x4, player_y
            add  x4, x4, :lo12:player_y
            ldr  x4, [x4]

            mov  x5, #INFINITE           // x5 = best_dist
            mov  x10, #-1           // x10 = best_type
            mov  x0, #0             // x0 = actual_type

            find_closest_type_loop:
            check_zombie:
                cbnz x0, check_flyer1

                adrp x12, zombie_status
                add  x12, x12, :lo12:zombie_status
                adrp x13, zombie_x
                add  x13, x13, :lo12:zombie_x
                adrp x14, zombie_y
                add  x14, x14, :lo12:zombie_y
                mov  x15, #ZOMBIE_BYTES
                b scan_enemies

            check_flyer1:
                cmp  x0, #1
                b.ne check_chaser1

                adrp x12, flyer1_status
                add  x12, x12, :lo12:flyer1_status
                adrp x13, flyer1_x
                add  x13, x13, :lo12:flyer1_x
                adrp x14, flyer1_y
                add  x14, x14, :lo12:flyer1_y
                mov  x15, #FLYER1_BYTES
                b scan_enemies

            check_chaser1:
                cmp  x0, #2
                b.ne check_tank1

                adrp x12, chaser1_status
                add  x12, x12, :lo12:chaser1_status
                adrp x13, chaser1_x
                add  x13, x13, :lo12:chaser1_x
                adrp x14, chaser1_y
                add  x14, x14, :lo12:chaser1_y
                mov  x15, #CHASER1_BYTES

                b scan_enemies

            check_tank1:
                adrp x12, tank1_status
                add  x12, x12, :lo12:tank1_status
                adrp x13, tank1_x
                add  x13, x13, :lo12:tank1_x
                adrp x14, tank1_y
                add  x14, x14, :lo12:tank1_y
                mov  x15, #TANK1_BYTES

            scan_enemies:
                mov  x9, #-8

            scan_enemy_loop:
                add  x9, x9, #8
                cmp  x9, x15
                b.ge next_enemy_type

                ldr  x16, [x12, x9]
                cbz  x16, scan_enemy_loop

                ldr  x16, [x13, x9]
                subs x6, x16, x3
                cneg x6, x6, mi
                cmp  x6, #SPELL1_RANGE
                b.gt scan_enemy_loop

                ldr  x17, [x14, x9]
                subs x7, x17, x4
                cneg x7, x7, mi
                cmp  x7, #SPELL1_RANGE
                b.gt scan_enemy_loop

                add  x8, x6, x7         
                cmp  x8, x5
                b.ge scan_enemy_loop

                mov  x5, x8            
                mov  x10, x0            
                mov  x11, x9            
                b scan_enemy_loop

            next_enemy_type:
                add  x0, x0, #1
                cmp  x0, #3
                b.le find_closest_type_loop

                cmp  x10, #0
                b.lt end_input

            spawn_spell1:
                adrp x1, spell1_status
                add  x1, x1, :lo12:spell1_status

                mov  x15, #-8
                find_free_spell1_slot:
                    add  x15, x15, #8
                    cmp  x15, #SPELL1_BYTES
                    b.ge end_input             
                    ldr  x2, [x1, x15]
                    cbnz x2, find_free_spell1_slot

                mov  x2, #1
                str  x2, [x1, x15]
                adrp x1, spell_attack_cd
                add  x1, x1, :lo12:spell_attack_cd
                mov  x2, #SPELL1_ATTACK_CD
                str  x2, [x1]

                adrp x1, spell1_x
                add  x1, x1, :lo12:spell1_x
                str  x3, [x1, x15]              

                adrp x1, spell1_y
                add  x1, x1, :lo12:spell1_y
                str  x4, [x1, x15]              

                adrp x1, spell1_speed
                add  x1, x1, :lo12:spell1_speed
                str  xzr, [x1, x15]             

                adrp x1, spell1_target_type
                add  x1, x1, :lo12:spell1_target_type
                str  x10, [x1, x15]

                adrp x1, spell1_target_index
                add  x1, x1, :lo12:spell1_target_index
                str  x11, [x1, x15]

                b end_input
        end_player_attack_spell1:

        player_attack_spell2:
            mov x2, #SPELL2_ATTACK_CD
            str x2, [x1]

            adrp x2, spell2_status
            add x2, x2, :lo12:spell2_status

            mov x10, #-8
            spell2_slot_loop:
                add x10, x10, #8
                cmp x10, #SPELL2_BYTES
                b.ge end_input

                ldr x3, [x2, x10]
                cbnz x3, spell2_slot_loop
            end_spell2_slot_loop:
            mov x3, #1
            str x3, [x2, x10]
            
            adrp x2, spell2_x
            add x2, x2, :lo12:spell2_x
            adrp x3, player_x
            add  x3, x3, :lo12:player_x
            ldr  x3, [x3]
            str x3, [x2, x10]
            
            adrp x2, spell2_y
            add x2, x2, :lo12:spell2_y
            adrp x3, player_y
            add  x3, x3, :lo12:player_y
            ldr  x3, [x3]
            str x3, [x2, x10]

            adrp x2, spell2_dx
            add x2, x2, :lo12:spell2_dx
            adrp x3, aim_dx
            add  x3, x3, :lo12:aim_dx
            ldr  x3, [x3]
            str x3, [x2, x10]
            
            adrp x2, spell2_dy
            add x2, x2, :lo12:spell2_dy
            adrp x3, aim_dy
            add  x3, x3, :lo12:aim_dy
            ldr  x3, [x3]
            str x3, [x2, x10]

            adrp x2, spell2_speed
            add x2, x2, :lo12:spell2_speed
            str xzr, [x2, x10]

            b end_input
        end_player_attack_spell2:

    end_player_attack:
    // -----------------------------------------------------------------------------------------------------------
    // 2 - MOVIMENTACAO AO LONGO DO EIXO
    
    // Identifica qual eixo esta se movendo pela paridade do penultimo bit, em x1 (penultimo bit, logica esperta)
    lsr x1, x0, #1

    // Armazenando sinal de logica pela paridade, em x2 (ultimo bit, logica esperta)
    and x2, x0, #1



    // -----------------------------------------------------------------------------------------------------------
    // 3 - LOGICA DE MOVIMENTACAO

    // Definindo em qual eixo andar
    cmp x1, #0  // x1 = eixo
    b.eq walk_y
    walk_x:
        adrp x3, player_x // x3 = endereco do eixo do player
        add x3, x3, :lo12:player_x
        b logic
    walk_y:
        adrp x3, player_y // x3 = endereco do eixo do player
        add x3, x3, :lo12:player_y


    // Comeco da movimentacao
    logic:
        ldr x4, [x3] // x4 = conteudo de x3 (valor da posicao do player no eixo)
        
        cmp x2, #0 // x2 = sinal de incremento no eixo do player
        b.ne walk_pos

        walk_neg:
            sub x4, x4, #1

            cmp x4, #INF_PLAYER_LIM // Limite do player (interior quadrado 31x31 atualmente)
            b.lt end_input // Limite atingido
            b store_walk

        walk_pos:
            add x4, x4, #1 // da um passo
            
            cmp x4, #SUP_PLAYER_LIM // Limite do player (interior quadrado 31x31 atualmente)
            b.gt end_input // Limite atingido
            b store_walk

        store_walk:
            str x4, [x3] // Atualizacao efetiva do deslocamento
            b end_input

    build_base:
        adrp x1, base_status
        add x1, x1, :lo12:base_status
        ldr x2, [x1]
        cbnz x2, end_input

        mov x2, #1
        str x2, [x1]
        b end_input

    build_tower1:
        adrp x1, score
        add x1, x1, :lo12:score
        ldr x2, [x1]

        adrp x3, tower1_unlock
        add x3, x3, :lo12:tower1_unlock
        ldr x4, [x3]
        cbnz x4, tower1_unlocked

        cmp x2, #TOWER1_UNLOCK_PRICE
        b.lt end_input

        sub x2, x2, #TOWER1_UNLOCK_PRICE
        str x2, [x1]

        mov x1, #1
        str x1, [x3]
        b end_input

        tower1_unlocked:
        cmp x2, #TOWER1_PRICE
        b.lt end_input

        adrp x1, tower1_status
        add x1, x1, :lo12:tower1_status
        
        mov x15, #-8 // i = 0
        tower1_status_loop:
            add x15, x15, #8
            cmp x15, #TOWER1_BYTES
            b.ge end_input

            ldr x2, [x1, x15]
            cbnz x2, tower1_status_loop

        adrp x1, tower1_x
        add x1, x1, :lo12:tower1_x
        adrp x2, player_x
        add x2, x2, :lo12:player_x
        ldr x2, [x2]
        mov x3, x2
        str x2, [x1, x15]

        adrp x1, tower1_y
        add x1, x1, :lo12:tower1_y
        adrp x2, player_y
        add x2, x2, :lo12:player_y
        ldr x2, [x2]
        mov x4, x2
        str x2, [x1, x15]

        cmp x3, #BASE_X
        b.ne tower1_not_in_base
        cmp x4, #BASE_Y
        b.ne tower1_not_in_base
        b end_input

        tower1_not_in_base:
        
        stp x29, x30, [sp, #-16]!
        bl something_in_x_y
        ldp x29, x30, [sp], #16
        cbnz x14, end_input

        adrp x1, tower1_status
        add x1, x1, :lo12:tower1_status
        mov x2, #1
        str x2, [x1, x15]

        adrp x1, tower1_health
        add x1, x1, :lo12:tower1_health
        mov x2, #TOWER1_HEALTH
        str x2, [x1, x15]

        adrp x1, tower1_attack_cd
        add x1, x1, :lo12:tower1_attack_cd
        mov x2, #TOWER1_ATTACK_CD
        str x2, [x1, x15]

        adrp x1, score
        add x1, x1, :lo12:score
        ldr x2, [x1]
        sub x2, x2, #TOWER1_PRICE
        str x2, [x1]

        b end_input

    build_tower2:
        adrp x1, score
        add x1, x1, :lo12:score
        ldr x2, [x1]

        adrp x3, tower2_unlock
        add x3, x3, :lo12:tower2_unlock
        ldr x4, [x3]
        cbnz x4, tower2_unlocked

        cmp x2, #TOWER2_UNLOCK_PRICE
        b.lt end_input

        sub x2, x2, #TOWER2_UNLOCK_PRICE
        str x2, [x1]

        mov x1, #1
        str x1, [x3]
        b end_input

        tower2_unlocked:
        cmp x2, #TOWER2_PRICE
        b.lt end_input

        adrp x1, tower2_status
        add x1, x1, :lo12:tower2_status
        
        mov x15, #-8 // i = 0
        tower2_status_loop:
            add x15, x15, #8
            cmp x15, #TOWER2_BYTES
            b.ge end_input

            ldr x2, [x1, x15]
            cbnz x2, tower2_status_loop

        adrp x1, tower2_x
        add x1, x1, :lo12:tower2_x
        adrp x2, player_x
        add x2, x2, :lo12:player_x
        ldr x2, [x2]
        mov x3, x2
        str x2, [x1, x15]

        adrp x1, tower2_y
        add x1, x1, :lo12:tower2_y
        adrp x2, player_y
        add x2, x2, :lo12:player_y
        ldr x2, [x2]
        mov x4, x2
        str x2, [x1, x15]

        cmp x3, #BASE_X
        b.ne tower2_not_in_base
        cmp x4, #BASE_Y
        b.ne tower2_not_in_base
        b end_input

        tower2_not_in_base:
        
        stp x29, x30, [sp, #-16]!
        bl something_in_x_y
        ldp x29, x30, [sp], #16
        cbnz x14, end_input

        adrp x1, tower2_status
        add x1, x1, :lo12:tower2_status
        mov x2, #1
        str x2, [x1, x15]

        adrp x1, tower2_health
        add x1, x1, :lo12:tower2_health
        mov x2, #TOWER2_HEALTH
        str x2, [x1, x15]

        adrp x1, tower2_attack_cd
        add x1, x1, :lo12:tower2_attack_cd
        mov x2, #TOWER2_ATTACK_CD
        str x2, [x1, x15]

        adrp x1, score
        add x1, x1, :lo12:score
        ldr x2, [x1]
        sub x2, x2, #TOWER2_PRICE
        str x2, [x1]

        b end_input

    build_tower3:
        adrp x1, score
        add x1, x1, :lo12:score
        ldr x2, [x1]

        adrp x3, tower3_unlock
        add x3, x3, :lo12:tower3_unlock
        ldr x4, [x3]
        cbnz x4, tower3_unlocked

        cmp x2, #TOWER3_UNLOCK_PRICE
        b.lt end_input

        sub x2, x2, #TOWER3_UNLOCK_PRICE
        str x2, [x1]

        mov x1, #1
        str x1, [x3]
        b end_input

        tower3_unlocked:
        cmp x2, #TOWER3_PRICE
        b.lt end_input

        adrp x1, tower3_status
        add x1, x1, :lo12:tower3_status
        
        mov x15, #-8 // i = 0
        tower3_status_loop:
            add x15, x15, #8
            cmp x15, #TOWER3_BYTES
            b.ge end_input

            ldr x2, [x1, x15]
            cbnz x2, tower3_status_loop

        adrp x1, tower3_x
        add x1, x1, :lo12:tower3_x
        adrp x2, player_x
        add x2, x2, :lo12:player_x
        ldr x2, [x2]
        mov x3, x2
        str x2, [x1, x15]

        adrp x1, tower3_y
        add x1, x1, :lo12:tower3_y
        adrp x2, player_y
        add x2, x2, :lo12:player_y
        ldr x2, [x2]
        mov x4, x2
        str x2, [x1, x15]

        cmp x3, #BASE_X
        b.ne tower3_not_in_base
        cmp x4, #BASE_Y
        b.ne tower3_not_in_base
        b end_input

        tower3_not_in_base:
        
        stp x29, x30, [sp, #-16]!
        bl something_in_x_y
        ldp x29, x30, [sp], #16
        cbnz x14, end_input

        adrp x1, tower3_status
        add x1, x1, :lo12:tower3_status
        mov x2, #1
        str x2, [x1, x15]

        adrp x1, tower3_health
        add x1, x1, :lo12:tower3_health
        mov x2, #TOWER3_HEALTH
        str x2, [x1, x15]

        adrp x1, tower3_attack_cd
        add x1, x1, :lo12:tower3_attack_cd
        mov x2, #TOWER3_ATTACK_CD
        str x2, [x1, x15]

        adrp x1, score
        add x1, x1, :lo12:score
        ldr x2, [x1]
        sub x2, x2, #TOWER3_PRICE
        str x2, [x1]

        b end_input

    build_wall:
        adrp x1, score
        add x1, x1, :lo12:score
        ldr x1, [x1]
        cmp x1, #WALL_PRICE
        b.lt end_input

        adrp x1, wall_status
        add x1, x1, :lo12:wall_status
        
        mov x15, #-8 // i = 0
        wall_status_loop:
            add x15, x15, #8
            cmp x15, #WALL_BYTES
            b.ge end_input

            ldr x2, [x1, x15]
            cbnz x2, wall_status_loop


        adrp x1, wall_x
        add x1, x1, :lo12:wall_x
        adrp x2, player_x
        add x2, x2, :lo12:player_x
        ldr x2, [x2]
        mov x3, x2
        str x2, [x1, x15]

        adrp x1, wall_y
        add x1, x1, :lo12:wall_y
        adrp x2, player_y
        add x2, x2, :lo12:player_y
        ldr x2, [x2]
        mov x4, x2
        str x2, [x1, x15]

        // Easter Egg
        cmp x3, #BASE_X
        b.ne end_easteregg
        cmp x4, #BASE_Y
        b.ne end_easteregg
        adrp x2, game_over
        add x2, x2, :lo12:game_over
        mov x3, #1
        str x3, [x2]
        b end_input
        // Easter Egg
        end_easteregg:

        stp x29, x30, [sp, #-16]!
        bl something_in_x_y
        ldp x29, x30, [sp], #16
        cbnz x14, end_input

        adrp x1, wall_status
        add x1, x1, :lo12:wall_status
        mov x2, #1
        str x2, [x1, x15]

        adrp x1, wall_health
        add x1, x1, :lo12:wall_health
        mov x2, #WALL_HEALTH
        str x2, [x1, x15]

        adrp x1, score
        add x1, x1, :lo12:score
        ldr x2, [x1]
        sub x2, x2, #WALL_PRICE
        str x2, [x1]

        b end_input

    sell_build:
        adrp x2, player_x
        add x2, x2, :lo12:player_x
        ldr x3, [x2]

        adrp x2, player_y
        add x2, x2, :lo12:player_y
        ldr x4, [x2]
        
        stp x29, x30, [sp, #-16]!
        bl something_in_x_y
        ldp x29, x30, [sp], #16
        cbz x14, end_input

        str xzr, [x5, x10]
        adrp x5, score
        add x5, x5, :lo12:score
        ldr x1, [x5]
        add x1, x1, x11
        str x1, [x5] 

        b end_input

    change_weapon:
        adrp x2, current_weapon
        add x2, x2, :lo12:current_weapon
        ldr x3, [x2]
        eor x3, x3, #1
        str x3, [x2]
        
        b end_input

    end_input:
        ret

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

rand_nuke_spawn_cd:
    stp x0, x1, [sp, #-16]!
    stp x4, x5, [sp, #-16]!
    // Sorteio do Cooldown da Nuke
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

    lsr  x5, x0, #16
    mov  x1, #10
    udiv x3, x5, x1
    msub x3, x3, x1, x5
    lsl  x3, x3, #3           // x3 = cooldown_cd * 8
    
    adrp x1, nuke_spawn_cds
    add x1, x1, :lo12:nuke_spawn_cds
    ldr x3, [x1, x3]

    ldp x4, x5, [sp], #16
    ldp x0, x1, [sp], #16

    ret

// -----------------------------------------------------------------------------------------------------------
// EOF
