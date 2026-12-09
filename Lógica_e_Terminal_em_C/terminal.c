#include <stdio.h>
#include <stdint.h>
#include <inttypes.h>
#include <stdarg.h>
#include <unistd.h>
#include <termios.h>
#include <stdlib.h>
#include <signal.h>

// 1 = Mostra o mapa completo (incluindo a area externa de spawn)
// 0 = Mostra apenas a arena jogavel (sem a area de spawn)
#define SHOW_SPAWN_AREA 0

// 1 = Mostra a borda de alcance das torres no mapa
// 0 = Oculta a borda de alcance das torres
#define SHOW_TOWER_RANGE 1

// 1 = Celulas compactas de 2 colunas (reduz largura em 33%, exige menos zoom out)
// 0 = Celulas padrao de 3 colunas
#define COMPACT_GRID 0

// Duracao da tarde antes de anoitecer (> day_time_max - DUSK_DURATION = Dia)
#define DUSK_DURATION 500

// Duracao (em frames) e limite do efeito visual de hit da spell
#define HIT_FX_TICKS    15
#define MAX_HIT_EFFECTS 600

// Icones base compartilhados entre o mapa e o HUD lateral
#define ICON_PLAYER   "👹"
#define ICON_BASE     "🏰"
#define ICON_SPELL1   "💣"
#define ICON_SPELL2   "🪩 "
#define ICON_HIT      "💥"
#define ICON_TOWER1   "🗿"
#define ICON_TOWER2   "🗼"
#define ICON_TOWER3   "📡"
#define ICON_WALL     "🟫"
#define ICON_ZOMBIE   "🧟"
#define ICON_CHASER1  "👽"
#define ICON_FLYER1   "🛸"
#define ICON_TANK1    "🧠"
#define ICON_NUKE     "🚀"

#if COMPACT_GRID
    #define CELL_WIDTH     2
    #define FRAME_TL       "╔═"
    #define FRAME_TR       "═╗"
    #define FRAME_BL       "╚═"
    #define FRAME_BR       "═╝"
    #define FRAME_H        "══"
    #define FRAME_VL       "║ "
    #define FRAME_VR       " ║"

    #define FENCE_TL       "┌─"
    #define FENCE_TR       "─┐"
    #define FENCE_BL       "└─"
    #define FENCE_BR       "─┘"
    #define FENCE_H        "──"
    #define FENCE_VL       "│ "
    #define FENCE_VR       " │"

    #define GLYPH_PLAYER   ICON_PLAYER
    #define GLYPH_BASE     ICON_BASE
    #define GLYPH_SPELL1   ICON_SPELL1
    #define GLYPH_SPELL2   ICON_SPELL2
    #define GLYPH_HIT      ICON_HIT
    #define GLYPH_TOWER1   ICON_TOWER1
    #define GLYPH_TOWER2   ICON_TOWER2
    #define GLYPH_TOWER3   ICON_TOWER3
    #define GLYPH_WALL     ICON_WALL
    #define GLYPH_ZOMBIE   ICON_ZOMBIE
    #define GLYPH_CHASER1  ICON_CHASER1
    #define GLYPH_FLYER1   ICON_FLYER1
    #define GLYPH_TANK1    ICON_TANK1
    #define GLYPH_NUKE     ICON_NUKE
    #define GLYPH_DOT      " ."
#else
    #define CELL_WIDTH     3
    #define FRAME_TL       " ╔═"
    #define FRAME_TR       "═╗ "
    #define FRAME_BL       " ╚═"
    #define FRAME_BR       "═╝ "
    #define FRAME_H        "═══"
    #define FRAME_VL       " ║ "
    #define FRAME_VR       " ║ "

    #define FENCE_TL       " ┌─"
    #define FENCE_TR       "─┐ "
    #define FENCE_BL       " └─"
    #define FENCE_BR       "─┘ "
    #define FENCE_H        "───"
    #define FENCE_VL       " │ "
    #define FENCE_VR       " │ "

    #define GLYPH_PLAYER   ICON_PLAYER " "
    #define GLYPH_BASE     ICON_BASE " "
    #define GLYPH_SPELL1   ICON_SPELL1 " "
    #define GLYPH_SPELL2   ICON_SPELL2 " "
    #define GLYPH_HIT      ICON_HIT " "
    #define GLYPH_TOWER1   ICON_TOWER1 " "
    #define GLYPH_TOWER2   ICON_TOWER2 " "
    #define GLYPH_TOWER3   ICON_TOWER3 " "
    #define GLYPH_WALL     ICON_WALL " "
    #define GLYPH_ZOMBIE   ICON_ZOMBIE " "
    #define GLYPH_CHASER1  ICON_CHASER1 " "
    #define GLYPH_FLYER1   ICON_FLYER1 " "
    #define GLYPH_TANK1    ICON_TANK1 " "
    #define GLYPH_NUKE     ICON_NUKE " "
    #define GLYPH_DOT      " . "
#endif

// Paleta TrueColor RGB (\033[48;2;R;G;Bm = fundo | \033[38;2;R;G;Bm = texto)
#define BG_RESET          "\033[0m"
#define BG_ARENA_DAY      "\033[48;2;56;108;60m"   // Verde claro (dia)
#define BG_ARENA_DUSK     "\033[48;2;41;82;46m"    // Verde intermediario (tarde)
#define BG_ARENA_NIGHT    "\033[48;2;28;56;32m"    // Verde floresta padrao (noite)
#define BG_RANGE1         "\033[48;2;42;76;45m"    // Verde musgo discreto (alcance Torre 1)
#define BG_RANGE2         "\033[48;2;32;65;72m"    // Azul ardosia discreto (alcance Torre 2)
#define BG_RANGE3         "\033[48;2;58;52;36m"    // Dourado fosco discreto (alcance Torre 3)
#define BG_RANGE_BOTH     "\033[48;2;37;70;58m"    // Tom intermediario (intersecao das bordas)
#define BG_SPAWN          "\033[48;2;36;20;48m"    // Roxo escuro visivel (area de spawn)

#define FG_ARENA_DOT_DAY   "\033[38;2;64;124;68m"
#define FG_ARENA_DOT_DUSK  "\033[38;2;47;96;52m"
#define FG_ARENA_DOT_NIGHT "\033[38;2;32;68;36m"
#define FG_SPAWN_DOT       "\033[38;2;70;38;85m"
#define FG_RANGE_DOT       "\033[97m"
#define FG_FENCE           "\033[38;2;130;145;110m"
#define FG_FRAME           "\033[1;38;2;115;175;130m"
#define FG_HUD_TEXT        "\033[0;38;2;225;235;225m"
#define FG_HUD_MUTED       "\033[0;38;2;150;165;155m"
#define FG_HUD_LOCK        "\033[0;38;2;235;175;75m"

// Configuracao e cores das barras de status
#define BAR_WIDTH    7
#define BAR_GLYPH    "▄"
#define BAR_EMPTY    "\033[38;2;75;90;80m"
#define BAR_HP_HIGH  "\033[38;2;85;220;105m"
#define BAR_HP_MID   "\033[38;2;240;200;65m"
#define BAR_HP_LOW   "\033[38;2;245;75;75m"
#define BAR_BASE_OK  "\033[38;2;90;195;255m"
#define BAR_CD_READY "\033[38;2;255;175;55m"
#define BAR_CD_WAIT  "\033[38;2;165;145;95m"
#define BAR_DAY_HIGH "\033[38;2;250;215;55m"   // Amarelo (dia)
#define BAR_DAY_MID  "\033[38;2;255;140;40m"   // Laranja (tarde)
#define BAR_DAY_LOW  "\033[38;2;165;95;245m"   // Roxo (noite)

// Cores do painel de Game Over
#define GO_BG        "\033[48;2;30;8;12m"
#define GO_FG_TITLE  "\033[1;38;2;255;75;75m"
#define GO_FG_TEXT   "\033[1;38;2;245;235;220m"

typedef enum {
    PHASE_NIGHT = 0,
    PHASE_DUSK  = 1,
    PHASE_DAY   = 2
} DayPhase;

typedef struct {
    int64_t x;
    int64_t y;
    int ticks;
} HitEffect;

extern void game_init(void);
extern void game_input(int64_t cmd);
extern void game_update(void);

// Constantes exportadas via .rodata no logic.s
extern const int64_t inf_world_lim, sup_world_lim;
extern const int64_t inf_player_lim, sup_player_lim;
extern const int64_t night_time;
extern const int64_t tower1_range, tower2_range, tower3_range;
extern const int64_t tower1_bytes, tower2_bytes, tower3_bytes;
extern const int64_t tower1_price, tower1_unlock_price;
extern const int64_t tower2_price, tower2_unlock_price;
extern const int64_t tower3_price, tower3_unlock_price;
extern const int64_t wall_bytes, wall_price;
extern const int64_t zombie_bytes, chaser1_bytes, flyer1_bytes, tank1_bytes;
extern const int64_t spell1_bytes, spell1_range_effect;
extern const int64_t spell2_bytes;
extern const int64_t max_player_health, max_base_health, max_spell1_attack_cd;

// Estado do jogo exportado via .data / .bss no logic.s
extern int64_t player_x, player_y, player_health;
extern int64_t current_weapon, aim_dx, aim_dy;
extern int64_t spell_attack_cd;
extern int64_t spell1_x[], spell1_y[], spell1_status[];
extern int64_t spell2_x[], spell2_y[], spell2_status[];
extern int64_t base_x, base_y, base_health, base_status;
extern int64_t score, game_over, kill_count, day_time;
extern int64_t zombie_x[], zombie_y[], zombie_health[], zombie_status[];
extern int64_t chaser1_x[], chaser1_y[], chaser1_health[], chaser1_status[];
extern int64_t flyer1_x[], flyer1_y[], flyer1_health[], flyer1_status[];
extern int64_t tank1_x[], tank1_y[], tank1_health[], tank1_status[];
extern int64_t tower1_x[], tower1_y[], tower1_health[], tower1_status[], tower1_unlock;
extern int64_t tower2_x[], tower2_y[], tower2_health[], tower2_status[], tower2_unlock;
extern int64_t tower3_x[], tower3_y[], tower3_health[], tower3_status[], tower3_unlock;
extern int64_t wall_x[], wall_y[], wall_health[], wall_status[];
extern int64_t nuke_x, nuke_y, nuke_despawn_cd, nuke_status;

static struct termios orig_term;
static int64_t day_time_max = 4500;

static DayPhase get_day_phase(int64_t t) {
    if (t > day_time_max - DUSK_DURATION) return PHASE_DAY;
    if (t > night_time)                   return PHASE_DUSK;
    return PHASE_NIGHT;
}

static void spawn_hit_effect(HitEffect *fx, int64_t x, int64_t y) {
    int empty_slot = -1;
    for (int i = 0; i < MAX_HIT_EFFECTS; i++) {
        if (fx[i].ticks > 0 && fx[i].x == x && fx[i].y == y) {
            fx[i].ticks = HIT_FX_TICKS;
            return;
        }
        if (fx[i].ticks <= 0 && empty_slot == -1) {
            empty_slot = i;
        }
    }
    if (empty_slot != -1) {
        fx[empty_slot].x = x;
        fx[empty_slot].y = y;
        fx[empty_slot].ticks = HIT_FX_TICKS;
    }
}

static int spell_matches_coord(int64_t ex, int64_t ey, int64_t max_spells1,
                               const int64_t *prev_spell_st,
                               const int64_t *prev_spell_x,
                               const int64_t *prev_spell_y,
                               int include_deactivated) {
    (void)prev_spell_x;
    (void)prev_spell_y;
    for (int64_t s = 0; s < max_spells1; s++) {
        if (spell1_status[s] == 1 && spell1_x[s] == ex && spell1_y[s] == ey) {
            return 1;
        }
        if (include_deactivated && prev_spell_st[s] == 1 && spell1_status[s] == 0) {
            if (llabs(ex - spell1_x[s]) <= spell1_range_effect &&
                llabs(ey - spell1_y[s]) <= spell1_range_effect) {
                return 1;
            }
        }
    }
    return 0;
}

static void buf_append(char *buf, size_t cap, size_t *pos, const char *fmt, ...) {
    if (*pos >= cap) return;
    va_list args;
    va_start(args, fmt);
    int w = vsnprintf(buf + *pos, cap - *pos, fmt, args);
    va_end(args);
    if (w < 0) return;
    if (*pos + (size_t)w >= cap) {
        *pos = cap - 1;
        buf[*pos] = '\0';
        return;
    }
    *pos += (size_t)w;
}

static void restore_term(void) {
    write(STDOUT_FILENO, "\033[?2026l\033[?25h\033[?1049l", 22);
    tcsetattr(STDIN_FILENO, TCSAFLUSH, &orig_term);
}

static void handle_fatal_signal(int sig) {
    restore_term();
    signal(sig, SIG_DFL);
    raise(sig);
}

static void write_all(int fd, const char *buf, size_t count) {
    size_t written = 0;
    while (written < count) {
        ssize_t n = write(fd, buf + written, count - written);
        if (n <= 0) break;
        written += (size_t)n;
    }
}

static const char *get_outer_frame_glyph(int64_t x, int64_t y, int64_t view_min, int64_t view_max) {
    int left   = (x == view_min - 1);
    int right  = (x == view_max + 1);
    int top    = (y == view_min - 1);
    int bottom = (y == view_max + 1);

    if (top && left)     return FRAME_TL;
    if (top && right)    return FRAME_TR;
    if (bottom && left)  return FRAME_BL;
    if (bottom && right) return FRAME_BR;
    if (top || bottom)   return FRAME_H;
    if (left)            return FRAME_VL;
    return FRAME_VR;
}

static const char *get_inner_fence_glyph(int64_t x, int64_t y) {
    int left   = (x == inf_player_lim - 1);
    int right  = (x == sup_player_lim + 1);
    int top    = (y == inf_player_lim - 1);
    int bottom = (y == sup_player_lim + 1);

    if (top && left)     return FENCE_TL;
    if (top && right)    return FENCE_TR;
    if (bottom && left)  return FENCE_BL;
    if (bottom && right) return FENCE_BR;
    if (top || bottom)   return FENCE_H;
    if (left)            return FENCE_VL;
    return FENCE_VR;
}

static int is_point_in_tower1_range(int64_t x, int64_t y, int64_t max_towers1) {
    for (int64_t i = 0; i < max_towers1; i++) {
        if (tower1_status[i] == 1) {
            if (llabs(x - tower1_x[i]) <= tower1_range &&
                llabs(y - tower1_y[i]) <= tower1_range) {
                return 1;
            }
        }
    }
    return 0;
}

static int is_point_in_tower2_range(int64_t x, int64_t y, int64_t max_towers2) {
    for (int64_t i = 0; i < max_towers2; i++) {
        if (tower2_status[i] == 1) {
            if (llabs(x - tower2_x[i]) <= tower2_range &&
                llabs(y - tower2_y[i]) <= tower2_range) {
                return 1;
            }
        }
    }
    return 0;
}

static int is_point_in_tower3_range(int64_t x, int64_t y, int64_t max_towers3) {
    for (int64_t i = 0; i < max_towers3; i++) {
        if (tower3_status[i] == 1) {
            if (llabs(x - tower3_x[i]) <= tower3_range &&
                llabs(y - tower3_y[i]) <= tower3_range) {
                return 1;
            }
        }
    }
    return 0;
}

static void append_progress_bar(char *buf, size_t cap, size_t *pos,
                                int64_t val, int64_t max_val, int width,
                                const char *fill_color) {
    if (max_val <= 0) max_val = 1;
    if (val < 0) val = 0;
    if (val > max_val) val = max_val;

    int filled = (int)((val * width) / max_val);
    if (val > 0 && filled == 0) filled = 1;

    buf_append(buf, cap, pos, "%s", fill_color);
    for (int i = 0; i < filled; i++) {
        buf_append(buf, cap, pos, BAR_GLYPH);
    }
    buf_append(buf, cap, pos, "%s", BAR_EMPTY);
    for (int i = filled; i < width; i++) {
        buf_append(buf, cap, pos, BAR_GLYPH);
    }
    buf_append(buf, cap, pos, "%s", FG_HUD_TEXT);
}

static void render_side_cost_row(char *buf, size_t cap, size_t *pos, const char *gap,
                                 int64_t unlocked, int64_t unlock_price, int64_t price) {
    if (!unlocked && unlock_price > 0) {
        const char *color = (score >= unlock_price) ? BAR_HP_HIGH : FG_HUD_LOCK;
        buf_append(buf, cap, pos, "%s%s║%s    🔒 Desbl:%4" PRId64 " %s║" BG_RESET,
                   gap, FG_FRAME, color, unlock_price, FG_FRAME);
    } else {
        const char *color = (score >= price) ? FG_HUD_MUTED : BAR_HP_LOW;
        buf_append(buf, cap, pos, "%s%s║%s     Custo: %-4" PRId64 "  %s║" BG_RESET,
                   gap, FG_FRAME, color, price, FG_FRAME);
    }
}

// Painel vertical a direita do mapa com contadores, custos e desbloqueios (20 colunas)
static void render_side_panel_row(char *buf, size_t cap, size_t *pos, int row_idx,
                                  int64_t active_towers1, int64_t max_towers1,
                                  int64_t active_towers2, int64_t max_towers2,
                                  int64_t active_towers3, int64_t max_towers3,
                                  int64_t active_walls,   int64_t max_walls,
                                  int64_t active_zombies, int64_t max_zombies,
                                  int64_t active_chasers, int64_t max_chasers,
                                  int64_t active_flyers,  int64_t max_flyers,
                                  int64_t active_tanks,   int64_t max_tanks) {
    if (row_idx < 0 || row_idx > 26) return;

    const char *gap = (CELL_WIDTH == 3) ? " " : "  ";

    switch (row_idx) {
        case 0:
            buf_append(buf, cap, pos, "%s%s╔══════════════════╗" BG_RESET, gap, FG_FRAME);
            break;
        case 1:
            buf_append(buf, cap, pos, "%s%s║%s    ENTIDADES     %s║" BG_RESET, gap, FG_FRAME, FG_HUD_TEXT, FG_FRAME);
            break;
        case 2:
        case 16:
            buf_append(buf, cap, pos, "%s%s╠══════════════════╣" BG_RESET, gap, FG_FRAME);
            break;
        case 3:
        case 6:
        case 9:
        case 12:
        case 15:
        case 17:
        case 19:
        case 21:
        case 23:
        case 25:
            buf_append(buf, cap, pos, "%s%s║                  ║" BG_RESET, gap, FG_FRAME);
            break;
        case 4:
            buf_append(buf, cap, pos, "%s%s║%s  " ICON_TOWER1 " T1: %3" PRId64 "/%-3" PRId64 "  %s║" BG_RESET,
                       gap, FG_FRAME, FG_HUD_TEXT, active_towers1, max_towers1, FG_FRAME);
            break;
        case 5:
            render_side_cost_row(buf, cap, pos, gap, tower1_unlock, tower1_unlock_price, tower1_price);
            break;
        case 7:
            buf_append(buf, cap, pos, "%s%s║%s  " ICON_TOWER2 " T2: %3" PRId64 "/%-3" PRId64 "  %s║" BG_RESET,
                       gap, FG_FRAME, FG_HUD_TEXT, active_towers2, max_towers2, FG_FRAME);
            break;
        case 8:
            render_side_cost_row(buf, cap, pos, gap, tower2_unlock, tower2_unlock_price, tower2_price);
            break;
        case 10:
            buf_append(buf, cap, pos, "%s%s║%s  " ICON_TOWER3 " T3: %3" PRId64 "/%-3" PRId64 "  %s║" BG_RESET,
                       gap, FG_FRAME, FG_HUD_TEXT, active_towers3, max_towers3, FG_FRAME);
            break;
        case 11:
            render_side_cost_row(buf, cap, pos, gap, tower3_unlock, tower3_unlock_price, tower3_price);
            break;
        case 13:
            buf_append(buf, cap, pos, "%s%s║%s  " ICON_WALL " M:  %3" PRId64 "/%-3" PRId64 "  %s║" BG_RESET,
                       gap, FG_FRAME, FG_HUD_TEXT, active_walls, max_walls, FG_FRAME);
            break;
        case 14:
            render_side_cost_row(buf, cap, pos, gap, 1, 0, wall_price);
            break;
        case 18:
            buf_append(buf, cap, pos, "%s%s║%s  " ICON_ZOMBIE " Z:  %3" PRId64 "/%-3" PRId64 "  %s║" BG_RESET,
                       gap, FG_FRAME, FG_HUD_TEXT, active_zombies, max_zombies, FG_FRAME);
            break;
        case 20:
            buf_append(buf, cap, pos, "%s%s║%s  " ICON_CHASER1 " C:  %3" PRId64 "/%-3" PRId64 "  %s║" BG_RESET,
                       gap, FG_FRAME, FG_HUD_TEXT, active_chasers, max_chasers, FG_FRAME);
            break;
        case 22:
            buf_append(buf, cap, pos, "%s%s║%s  " ICON_FLYER1 " V:  %3" PRId64 "/%-3" PRId64 "  %s║" BG_RESET,
                       gap, FG_FRAME, FG_HUD_TEXT, active_flyers, max_flyers, FG_FRAME);
            break;
        case 24:
            buf_append(buf, cap, pos, "%s%s║%s  " ICON_TANK1 " K:  %3" PRId64 "/%-3" PRId64 "  %s║" BG_RESET,
                       gap, FG_FRAME, FG_HUD_TEXT, active_tanks, max_tanks, FG_FRAME);
            break;
        case 26:
            buf_append(buf, cap, pos, "%s%s╚══════════════════╝" BG_RESET, gap, FG_FRAME);
            break;
    }
}

// Dois HUDs horizontais inferiores alinhados a largura total (mapa + painel lateral)
static void render_bottom_huds(char *buf, size_t cap, size_t *pos,
                               int64_t view_min, int64_t view_max,
                               DayPhase phase) {
    const int total_cells = (int)(view_max - view_min + 3);
    const int total_cols  = total_cells * CELL_WIDTH;
    const int margin      = (CELL_WIDTH == 3) ? 1 : 0;
    // Soma exatamente as 22 colunas do conjunto direito (espaco entre blocos + 20 cols do painel)
    const int box_cols    = (total_cols - (2 * margin)) + 22;
    const int inner_w     = box_cols - 2;

    // Cor da barra de HP do jogador
    const char *hp_color = BAR_HP_HIGH;
    if (max_player_health > 0) {
        if (player_health * 4 <= max_player_health) {
            hp_color = BAR_HP_LOW;
        } else if (player_health * 2 <= max_player_health) {
            hp_color = BAR_HP_MID;
        }
    }

    // Cor da barra de HP da Base
    const char *base_color = BAR_BASE_OK;
    if (max_base_health > 0) {
        if (base_health * 4 <= max_base_health) {
            base_color = BAR_HP_LOW;
        } else if (base_health * 2 <= max_base_health) {
            base_color = BAR_HP_MID;
        }
    }

    // Carga do ataque (cheia = pronta para disparar)
    int64_t cd_max = (current_weapon == 0)
        ? ((max_spell1_attack_cd > 0) ? max_spell1_attack_cd : 1)
        : 5;
    int64_t atk_ready = cd_max - spell_attack_cd;
    if (atk_ready < 0) atk_ready = 0;
    const char *atk_color  = (spell_attack_cd == 0) ? BAR_CD_READY : BAR_CD_WAIT;
    const char *weapon_ico = (current_weapon == 0) ? ICON_SPELL1 : ICON_SPELL2;

    // Cor da barra do ciclo Dia / Tarde / Noite (Amarelo -> Laranja -> Roxo)
    const char *day_color = BAR_DAY_LOW;
    if (phase == PHASE_DAY) {
        day_color = BAR_DAY_HIGH;
    } else if (phase == PHASE_DUSK) {
        day_color = BAR_DAY_MID;
    }

    const int bar_w       = (inner_w >= 100) ? BAR_WIDTH : 6;
    const char *sep       = (inner_w >= 100) ? "  |  " : " | ";
    const int sep_len     = (inner_w >= 100) ? 5 : 3;
    const int atk_lbl_len = (inner_w >= 100) ? 13 : 9;

    char atk_lbl[32];
    if (inner_w >= 100) {
        snprintf(atk_lbl, sizeof(atk_lbl), "Ataque (%s): ", weapon_ico);
    } else {
        snprintf(atk_lbl, sizeof(atk_lbl), "Atq(%s): ", weapon_ico);
    }

    char tail_text[128];
    int tail_len = snprintf(tail_text, sizeof(tail_text),
        "%sKills: %" PRId64 "%sScore: %" PRId64 "%sDia: ", sep, kill_count, sep, score, sep);
    if (tail_len < 0) tail_len = 0;

    // " HP: " (5) + bar + sep + "Base: " (6) + bar + sep + atk_lbl + bar + tail_text + day_bar
    int vis_len = 11 + atk_lbl_len + (2 * sep_len) + (4 * bar_w) + tail_len;
    int pad_s   = inner_w - vis_len;
    if (pad_s < 0) pad_s = 0;

    // 1o HUD Inferior: Status com barras
    buf_append(buf, cap, pos, "%*s%s╔", margin, "", FG_FRAME);
    for (int i = 0; i < inner_w; i++) {
        buf_append(buf, cap, pos, "═");
    }
    buf_append(buf, cap, pos, "╗" BG_RESET "\033[K\n");

    buf_append(buf, cap, pos, "%*s%s║%s HP: ", margin, "", FG_FRAME, FG_HUD_TEXT);
    append_progress_bar(buf, cap, pos, player_health, max_player_health, bar_w, hp_color);

    buf_append(buf, cap, pos, "%s%sBase: ", FG_HUD_TEXT, sep);
    if (base_status == 1) {
        append_progress_bar(buf, cap, pos, base_health, max_base_health, bar_w, base_color);
    } else {
        buf_append(buf, cap, pos, "%s%*s%s", BAR_EMPTY, bar_w, "OFF ", FG_HUD_TEXT);
    }

    buf_append(buf, cap, pos, "%s%s%s", FG_HUD_TEXT, sep, atk_lbl);
    append_progress_bar(buf, cap, pos, atk_ready, cd_max, bar_w, atk_color);

    buf_append(buf, cap, pos, "%s%s", FG_HUD_TEXT, tail_text);
    append_progress_bar(buf, cap, pos, day_time, day_time_max, bar_w, day_color);

    buf_append(buf, cap, pos, "%*s%s║" BG_RESET "\033[K\n",
        pad_s, "", FG_FRAME);

    buf_append(buf, cap, pos, "%*s%s╚", margin, "", FG_FRAME);
    for (int i = 0; i < inner_w; i++) {
        buf_append(buf, cap, pos, "═");
    }
    buf_append(buf, cap, pos, "╝" BG_RESET "\033[K\n");

    // 2o HUD Inferior: Comandos em duas linhas para alinhar sem truncar
    const char *cmd_l1 = (inner_w >= 100)
        ? " [WASD] Mover/Mirar  |  [Espaco] Atacar  |  [Q] Arma  |  [B] Base  |  [T] T1  |  [Y] T2  |  [G] T3"
        : " [WASD] Mover/Mirar | [Espaco] Atacar | [Q] Arma | [B] Base | [T] T1 | [Y] T2 | [G] T3";
    const char *cmd_l2 = (inner_w >= 100)
        ? " [F] Muro  |  [V] Vender  |  [R] Reiniciar  |  [P] Sair"
        : " [F] Muro | [V] Vender | [R] Reiniciar | [P] Sair";

    char line1[256], line2[256];
    int l1 = snprintf(line1, sizeof(line1), "%s", cmd_l1);
    int l2 = snprintf(line2, sizeof(line2), "%s", cmd_l2);
    if (l1 < 0) l1 = 0;
    if (l2 < 0) l2 = 0;
    if (l1 > inner_w) { l1 = inner_w; line1[inner_w] = '\0'; }
    if (l2 > inner_w) { l2 = inner_w; line2[inner_w] = '\0'; }

    int pad_c1 = inner_w - l1;
    int pad_c2 = inner_w - l2;

    buf_append(buf, cap, pos, "%*s%s╔", margin, "", FG_FRAME);
    for (int i = 0; i < inner_w; i++) {
        buf_append(buf, cap, pos, "═");
    }
    buf_append(buf, cap, pos, "╗" BG_RESET "\033[K\n");

    buf_append(buf, cap, pos, "%*s%s║%s%s%*s%s║" BG_RESET "\033[K\n",
        margin, "", FG_FRAME, FG_HUD_TEXT, line1, pad_c1, "", FG_FRAME);

    buf_append(buf, cap, pos, "%*s%s║%s%s%*s%s║" BG_RESET "\033[K\n",
        margin, "", FG_FRAME, FG_HUD_TEXT, line2, pad_c2, "", FG_FRAME);

    buf_append(buf, cap, pos, "%*s%s╚", margin, "", FG_FRAME);
    for (int i = 0; i < inner_w; i++) {
        buf_append(buf, cap, pos, "═");
    }
    buf_append(buf, cap, pos, "╝" BG_RESET "\033[K\033[J");
}

static void render_game_over_overlay(char *buf, size_t cap, size_t *pos,
                                     int64_t view_min, int64_t view_max) {
    const int total_cells = (int)(view_max - view_min + 3);
    const int total_cols  = total_cells * CELL_WIDTH;
    const int box_w = 64;
    const int box_h = 14;

    int top_row  = (total_cells - box_h) / 2 + 1;
    int left_col = (total_cols - box_w) / 2 + 1;
    if (top_row < 1) top_row = 1;
    if (left_col < 1) left_col = 1;

    char stats_text[64];
    int st_len = snprintf(stats_text, sizeof(stats_text),
        "Score Final: %" PRId64 "   |   Kills: %" PRId64, score, kill_count);
    if (st_len < 0) st_len = 0;
    int pad_l = (62 - st_len) / 2;
    if (pad_l < 0) pad_l = 0;
    int pad_r = 62 - st_len - pad_l;
    if (pad_r < 0) pad_r = 0;

    static const char *art[4] = {
        "║      ▄███▄ ▄███▄ █▄ ▄█ █████    ▄███▄ █   █ █████ ████▄      ║",
        "║      █     █   █ █▀█▀█ █▄▄      █   █ █   █ █▄▄   █▄▄▄▀      ║",
        "║      █ ▀██ █████ █   █ █▀▀      █   █ ▀▄ ▄▀ █▀▀   █ ▀█▄      ║",
        "║      ▀███▀ █   █ █   █ █████    ▀███▀  ▀█▀  █████ █   █      ║"
    };

    int r = top_row;

    buf_append(buf, cap, pos, "\033[%d;%dH%s%s╔══════════════════════════════════════════════════════════════╗", r++, left_col, GO_BG, GO_FG_TITLE);
    buf_append(buf, cap, pos, "\033[%d;%dH║                                                              ║", r++, left_col);

    for (int i = 0; i < 4; i++) {
        buf_append(buf, cap, pos, "\033[%d;%dH%s", r++, left_col, art[i]);
    }

    buf_append(buf, cap, pos, "\033[%d;%dH║                                                              ║", r++, left_col);
    buf_append(buf, cap, pos, "\033[%d;%dH║      \033[38;2;140;55;60m──────────────────────────────────────────────────%s      ║", r++, left_col, GO_FG_TITLE);
    buf_append(buf, cap, pos, "\033[%d;%dH║                                                              ║", r++, left_col);
    buf_append(buf, cap, pos, "\033[%d;%dH║%s%*s%s%*s%s║", r++, left_col, GO_FG_TEXT, pad_l, "", stats_text, pad_r, "", GO_FG_TITLE);
    buf_append(buf, cap, pos, "\033[%d;%dH║                                                              ║", r++, left_col);
    buf_append(buf, cap, pos, "\033[%d;%dH║%s             [R] Jogar Novamente      [P] Sair                %s║", r++, left_col, GO_FG_TEXT, GO_FG_TITLE);
    buf_append(buf, cap, pos, "\033[%d;%dH║                                                              ║", r++, left_col);
    buf_append(buf, cap, pos, "\033[%d;%dH╚══════════════════════════════════════════════════════════════╝" BG_RESET, r++, left_col);

    // Reposiciona o cursor abaixo das duas caixas do HUD inferior (3 + 4 linhas)
    buf_append(buf, cap, pos, "\033[%d;1H", total_cells + 8);
}

int main(void) {
    tcgetattr(STDIN_FILENO, &orig_term);
    atexit(restore_term);
    signal(SIGINT,  handle_fatal_signal);
    signal(SIGTERM, handle_fatal_signal);
    signal(SIGSEGV, handle_fatal_signal);
    signal(SIGBUS,  handle_fatal_signal);
    signal(SIGILL,  handle_fatal_signal);
    signal(SIGABRT, handle_fatal_signal);

    struct termios raw = orig_term;
    raw.c_lflag &= ~(ECHO | ICANON);
    raw.c_cc[VMIN] = 0;
    raw.c_cc[VTIME] = 0;
    tcsetattr(STDIN_FILENO, TCSAFLUSH, &raw);

    game_init();
    day_time_max = (day_time > 0) ? day_time : 4500;

    const int64_t view_min    = SHOW_SPAWN_AREA ? inf_world_lim : inf_player_lim;
    const int64_t view_max    = SHOW_SPAWN_AREA ? sup_world_lim : sup_player_lim;
    const int64_t max_spells1 = spell1_bytes / 8;
    const int64_t max_spells2 = spell2_bytes / 8;
    const int64_t max_zombies = zombie_bytes / 8;
    const int64_t max_chasers = chaser1_bytes / 8;
    const int64_t max_flyers  = flyer1_bytes / 8;
    const int64_t max_tanks   = tank1_bytes / 8;
    const int64_t max_towers1 = tower1_bytes / 8;
    const int64_t max_towers2 = tower2_bytes / 8;
    const int64_t max_towers3 = tower3_bytes / 8;
    const int64_t max_walls   = wall_bytes / 8;

    int64_t *prev_spell_st  = calloc((size_t)(max_spells1 > 0 ? max_spells1 : 1), sizeof(int64_t));
    int64_t *prev_spell_x   = calloc((size_t)(max_spells1 > 0 ? max_spells1 : 1), sizeof(int64_t));
    int64_t *prev_spell_y   = calloc((size_t)(max_spells1 > 0 ? max_spells1 : 1), sizeof(int64_t));
    int64_t *prev_zombie_st = calloc((size_t)(max_zombies > 0 ? max_zombies : 1), sizeof(int64_t));
    int64_t *prev_zombie_hp = calloc((size_t)(max_zombies > 0 ? max_zombies : 1), sizeof(int64_t));
    int64_t *prev_zombie_x  = calloc((size_t)(max_zombies > 0 ? max_zombies : 1), sizeof(int64_t));
    int64_t *prev_zombie_y  = calloc((size_t)(max_zombies > 0 ? max_zombies : 1), sizeof(int64_t));
    int64_t *prev_chaser_st = calloc((size_t)(max_chasers > 0 ? max_chasers : 1), sizeof(int64_t));
    int64_t *prev_chaser_hp = calloc((size_t)(max_chasers > 0 ? max_chasers : 1), sizeof(int64_t));
    int64_t *prev_chaser_x  = calloc((size_t)(max_chasers > 0 ? max_chasers : 1), sizeof(int64_t));
    int64_t *prev_chaser_y  = calloc((size_t)(max_chasers > 0 ? max_chasers : 1), sizeof(int64_t));
    int64_t *prev_flyer_st  = calloc((size_t)(max_flyers  > 0 ? max_flyers  : 1), sizeof(int64_t));
    int64_t *prev_flyer_hp  = calloc((size_t)(max_flyers  > 0 ? max_flyers  : 1), sizeof(int64_t));
    int64_t *prev_flyer_x   = calloc((size_t)(max_flyers  > 0 ? max_flyers  : 1), sizeof(int64_t));
    int64_t *prev_flyer_y   = calloc((size_t)(max_flyers  > 0 ? max_flyers  : 1), sizeof(int64_t));
    int64_t *prev_tank_st   = calloc((size_t)(max_tanks   > 0 ? max_tanks   : 1), sizeof(int64_t));
    int64_t *prev_tank_hp   = calloc((size_t)(max_tanks   > 0 ? max_tanks   : 1), sizeof(int64_t));
    int64_t *prev_tank_x    = calloc((size_t)(max_tanks   > 0 ? max_tanks   : 1), sizeof(int64_t));
    int64_t *prev_tank_y    = calloc((size_t)(max_tanks   > 0 ? max_tanks   : 1), sizeof(int64_t));
    HitEffect hit_effects[MAX_HIT_EFFECTS] = {0};

    int64_t nuke_despawn_max = 1000;
    int64_t prev_nuke_st     = 0;
    uint8_t nuke_blink_phase = 0;

    write(STDOUT_FILENO, "\033[?1049h\033[?25l\033[2J", 18);

    static char frame[262144];
    char c;

    while (1) {
        while (read(STDIN_FILENO, &c, 1) > 0) {
            if (c == 'p' || c == 'P') return 0;
            if (c == 'w' || c == 'W') { aim_dx = 0;  aim_dy = -1; game_input(0); }
            if (c == 's' || c == 'S') { aim_dx = 0;  aim_dy = 1;  game_input(1); }
            if (c == 'a' || c == 'A') { aim_dx = -1; aim_dy = 0;  game_input(2); }
            if (c == 'd' || c == 'D') { aim_dx = 1;  aim_dy = 0;  game_input(3); }
            if (c == 'b' || c == 'B') game_input(4);
            if (c == 't' || c == 'T') game_input(5);
            if (c == 'f' || c == 'F') game_input(6);
            if (c == 'y' || c == 'Y') game_input(7);
            if (c == ' ') game_input(8);
            if (c == 'g' || c == 'G') game_input(9);
            if (c == 'v' || c == 'V') game_input(10);
            if (c == 'q' || c == 'Q') game_input(11);
            if (c == 'r' || c == 'R') {
                game_init();
                day_time_max = (day_time > 0) ? day_time : 4500;
                prev_nuke_st = 0;
                nuke_blink_phase = 0;
                for (int i = 0; i < MAX_HIT_EFFECTS; i++) hit_effects[i].ticks = 0;
            }
        }

        for (int64_t i = 0; i < max_spells1; i++) {
            prev_spell_st[i] = spell1_status[i];
            prev_spell_x[i]  = spell1_x[i];
            prev_spell_y[i]  = spell1_y[i];
        }
        for (int64_t i = 0; i < max_zombies; i++) {
            prev_zombie_st[i] = zombie_status[i];
            prev_zombie_hp[i] = zombie_health[i];
            prev_zombie_x[i]  = zombie_x[i];
            prev_zombie_y[i]  = zombie_y[i];
        }
        for (int64_t i = 0; i < max_chasers; i++) {
            prev_chaser_st[i] = chaser1_status[i];
            prev_chaser_hp[i] = chaser1_health[i];
            prev_chaser_x[i]  = chaser1_x[i];
            prev_chaser_y[i]  = chaser1_y[i];
        }
        for (int64_t i = 0; i < max_flyers; i++) {
            prev_flyer_st[i] = flyer1_status[i];
            prev_flyer_hp[i] = flyer1_health[i];
            prev_flyer_x[i]  = flyer1_x[i];
            prev_flyer_y[i]  = flyer1_y[i];
        }
        for (int64_t i = 0; i < max_tanks; i++) {
            prev_tank_st[i] = tank1_status[i];
            prev_tank_hp[i] = tank1_health[i];
            prev_tank_x[i]  = tank1_x[i];
            prev_tank_y[i]  = tank1_y[i];
        }

        game_update();

        for (int i = 0; i < MAX_HIT_EFFECTS; i++) {
            if (hit_effects[i].ticks > 0) hit_effects[i].ticks--;
        }

        // Explosao da nuke em todos os inimigos que estavam vivos no momento da detonacao
        if (prev_nuke_st == 1 && nuke_status == 0 && player_x == nuke_x && player_y == nuke_y) {
            for (int64_t i = 0; i < max_zombies; i++) {
                if (prev_zombie_st[i] == 1) {
                    spawn_hit_effect(hit_effects, prev_zombie_x[i], prev_zombie_y[i]);
                }
            }
            for (int64_t i = 0; i < max_chasers; i++) {
                if (prev_chaser_st[i] == 1) {
                    spawn_hit_effect(hit_effects, prev_chaser_x[i], prev_chaser_y[i]);
                }
            }
            for (int64_t i = 0; i < max_flyers; i++) {
                if (prev_flyer_st[i] == 1) {
                    spawn_hit_effect(hit_effects, prev_flyer_x[i], prev_flyer_y[i]);
                }
            }
            for (int64_t i = 0; i < max_tanks; i++) {
                if (prev_tank_st[i] == 1) {
                    spawn_hit_effect(hit_effects, prev_tank_x[i], prev_tank_y[i]);
                }
            }
        }

        int show_nuke = 0;
        if (nuke_status == 1) {
            if (prev_nuke_st == 0) {
                nuke_despawn_max = nuke_despawn_cd + 1;
                nuke_blink_phase = 0x80;
            }
            int64_t quarter = nuke_despawn_max >> 2;
            if (quarter > 0 && nuke_despawn_cd <= quarter) {
                uint8_t step = (uint8_t)(16 + ((quarter - nuke_despawn_cd) * 112) / quarter);
                nuke_blink_phase = (uint8_t)(nuke_blink_phase + step);
                show_nuke = (nuke_blink_phase & 0x80) != 0;
            } else {
                show_nuke = 1;
            }
        } else {
            nuke_blink_phase = 0;
        }
        prev_nuke_st = nuke_status;

        for (int64_t i = 0; i < max_zombies; i++) {
            int damaged = (prev_zombie_st[i] == 1) &&
                          (zombie_status[i] == 0 || zombie_health[i] < prev_zombie_hp[i]);
            if ((zombie_status[i] == 1 || damaged) &&
                spell_matches_coord(zombie_x[i], zombie_y[i], max_spells1,
                                    prev_spell_st, prev_spell_x, prev_spell_y, damaged)) {
                spawn_hit_effect(hit_effects, zombie_x[i], zombie_y[i]);
            }
        }

        for (int64_t i = 0; i < max_chasers; i++) {
            int damaged = (prev_chaser_st[i] == 1) &&
                          (chaser1_status[i] == 0 || chaser1_health[i] < prev_chaser_hp[i]);
            if ((chaser1_status[i] == 1 || damaged) &&
                spell_matches_coord(chaser1_x[i], chaser1_y[i], max_spells1,
                                    prev_spell_st, prev_spell_x, prev_spell_y, damaged)) {
                spawn_hit_effect(hit_effects, chaser1_x[i], chaser1_y[i]);
            }
        }

        for (int64_t i = 0; i < max_flyers; i++) {
            int damaged = (prev_flyer_st[i] == 1) &&
                          (flyer1_status[i] == 0 || flyer1_health[i] < prev_flyer_hp[i]);
            if ((flyer1_status[i] == 1 || damaged) &&
                spell_matches_coord(flyer1_x[i], flyer1_y[i], max_spells1,
                                    prev_spell_st, prev_spell_x, prev_spell_y, damaged)) {
                spawn_hit_effect(hit_effects, flyer1_x[i], flyer1_y[i]);
            }
        }

        for (int64_t i = 0; i < max_tanks; i++) {
            int damaged = (prev_tank_st[i] == 1) &&
                          (tank1_status[i] == 0 || tank1_health[i] < prev_tank_hp[i]);
            if ((tank1_status[i] == 1 || damaged) &&
                spell_matches_coord(tank1_x[i], tank1_y[i], max_spells1,
                                    prev_spell_st, prev_spell_x, prev_spell_y, damaged)) {
                spawn_hit_effect(hit_effects, tank1_x[i], tank1_y[i]);
            }
        }

        DayPhase phase = get_day_phase(day_time);

        const char *arena_bg  = BG_ARENA_NIGHT;
        const char *arena_dot = FG_ARENA_DOT_NIGHT;
        if (phase == PHASE_DAY) {
            arena_bg  = BG_ARENA_DAY;
            arena_dot = FG_ARENA_DOT_DAY;
        } else if (phase == PHASE_DUSK) {
            arena_bg  = BG_ARENA_DUSK;
            arena_dot = FG_ARENA_DOT_DUSK;
        }

        int64_t active_zombies = 0;
        for (int64_t i = 0; i < max_zombies; i++) {
            if (zombie_status[i] == 1) active_zombies++;
        }

        int64_t active_chasers = 0;
        for (int64_t i = 0; i < max_chasers; i++) {
            if (chaser1_status[i] == 1) active_chasers++;
        }

        int64_t active_flyers = 0;
        for (int64_t i = 0; i < max_flyers; i++) {
            if (flyer1_status[i] == 1) active_flyers++;
        }

        int64_t active_tanks = 0;
        for (int64_t i = 0; i < max_tanks; i++) {
            if (tank1_status[i] == 1) active_tanks++;
        }

        int64_t active_towers1 = 0;
        for (int64_t i = 0; i < max_towers1; i++) {
            if (tower1_status[i] == 1) active_towers1++;
        }

        int64_t active_towers2 = 0;
        for (int64_t i = 0; i < max_towers2; i++) {
            if (tower2_status[i] == 1) active_towers2++;
        }

        int64_t active_towers3 = 0;
        for (int64_t i = 0; i < max_towers3; i++) {
            if (tower3_status[i] == 1) active_towers3++;
        }

        int64_t active_walls = 0;
        for (int64_t i = 0; i < max_walls; i++) {
            if (wall_status[i] == 1) active_walls++;
        }

        // Inicia modo sincronizado (\033[?2026h) para evitar flick/tearing
        size_t pos = 0;
        buf_append(frame, sizeof(frame), &pos, "\033[?2026h\033[H");

        for (int64_t y = view_min - 1; y <= view_max + 1; y++) {
            const char *cur_bg = BG_RESET;
            const char *cur_fg = "";

            for (int64_t x = view_min - 1; x <= view_max + 1; x++) {
                int out_x = (x < view_min || x > view_max);
                int out_y = (y < view_min || y > view_max);

                if (out_x || out_y) {
                    if (cur_bg != BG_RESET) {
                        buf_append(frame, sizeof(frame), &pos, BG_RESET);
                        cur_bg = BG_RESET;
                        cur_fg = "";
                    }
                    if (cur_fg != FG_FRAME) {
                        buf_append(frame, sizeof(frame), &pos, "%s", FG_FRAME);
                        cur_fg = FG_FRAME;
                    }
                    buf_append(frame, sizeof(frame), &pos, "%s", get_outer_frame_glyph(x, y, view_min, view_max));
                    continue;
                }

                int is_spawn_area =
                    (x < inf_player_lim - 1 || x > sup_player_lim + 1 ||
                     y < inf_player_lim - 1 || y > sup_player_lim + 1);

                int is_player_border =
                    ((x == inf_player_lim - 1 || x == sup_player_lim + 1) &&
                     (y >= inf_player_lim - 1 && y <= sup_player_lim + 1)) ||
                    ((y == inf_player_lim - 1 || y == sup_player_lim + 1) &&
                     (x >= inf_player_lim - 1 && x <= sup_player_lim + 1));

                int is_range1_border = 0;
                int is_range2_border = 0;
                int is_range3_border = 0;
#if SHOW_TOWER_RANGE
                if (!is_spawn_area && !is_player_border) {
                    int in1 = is_point_in_tower1_range(x, y, max_towers1);
                    if (in1 && (!is_point_in_tower1_range(x, y - 1, max_towers1) ||
                                !is_point_in_tower1_range(x, y + 1, max_towers1) ||
                                !is_point_in_tower1_range(x - 1, y, max_towers1) ||
                                !is_point_in_tower1_range(x + 1, y, max_towers1))) {
                        is_range1_border = 1;
                    }

                    int in2 = is_point_in_tower2_range(x, y, max_towers2);
                    if (in2 && (!is_point_in_tower2_range(x, y - 1, max_towers2) ||
                                !is_point_in_tower2_range(x, y + 1, max_towers2) ||
                                !is_point_in_tower2_range(x - 1, y, max_towers2) ||
                                !is_point_in_tower2_range(x + 1, y, max_towers2))) {
                        is_range2_border = 1;
                    }

                    int in3 = is_point_in_tower3_range(x, y, max_towers3);
                    if (in3 && (!is_point_in_tower3_range(x, y - 1, max_towers3) ||
                                !is_point_in_tower3_range(x, y + 1, max_towers3) ||
                                !is_point_in_tower3_range(x - 1, y, max_towers3) ||
                                !is_point_in_tower3_range(x + 1, y, max_towers3))) {
                        is_range3_border = 1;
                    }
                }
#endif
                int is_range_border = (is_range1_border || is_range2_border || is_range3_border);

                const char *bg = arena_bg;
                if (is_spawn_area) {
                    bg = BG_SPAWN;
                } else if ((is_range1_border + is_range2_border + is_range3_border) >= 2) {
                    bg = BG_RANGE_BOTH;
                } else if (is_range3_border) {
                    bg = BG_RANGE3;
                } else if (is_range2_border) {
                    bg = BG_RANGE2;
                } else if (is_range1_border) {
                    bg = BG_RANGE1;
                }

                const char *fg = NULL;
                const char *glyph = NULL;

                if (x == player_x && y == player_y) {
                    glyph = GLYPH_PLAYER;
                } else if (base_status == 1 && x == base_x && y == base_y) {
                    glyph = GLYPH_BASE;
                } else {
                    for (int i = 0; i < MAX_HIT_EFFECTS; i++) {
                        if (hit_effects[i].ticks > 0 && hit_effects[i].x == x && hit_effects[i].y == y) {
                            glyph = GLYPH_HIT;
                            break;
                        }
                    }
                    if (!glyph) {
                        for (int64_t i = 0; i < max_spells1; i++) {
                            if (spell1_status[i] == 1 && spell1_x[i] == x && spell1_y[i] == y) {
                                glyph = GLYPH_SPELL1;
                                break;
                            }
                        }
                    }
                    if (!glyph) {
                        for (int64_t i = 0; i < max_spells2; i++) {
                            if (spell2_status[i] == 1 && spell2_x[i] == x && spell2_y[i] == y) {
                                glyph = GLYPH_SPELL2;
                                break;
                            }
                        }
                    }
                    if (!glyph && show_nuke && nuke_x == x && nuke_y == y) {
                        glyph = GLYPH_NUKE;
                    }
                    if (!glyph) {
                        for (int64_t i = 0; i < max_flyers; i++) {
                            if (flyer1_status[i] == 1 && flyer1_x[i] == x && flyer1_y[i] == y) {
                                glyph = GLYPH_FLYER1;
                                break;
                            }
                        }
                    }
                    if (!glyph) {
                        for (int64_t i = 0; i < max_chasers; i++) {
                            if (chaser1_status[i] == 1 && chaser1_x[i] == x && chaser1_y[i] == y) {
                                glyph = GLYPH_CHASER1;
                                break;
                            }
                        }
                    }
                    if (!glyph) {
                        for (int64_t i = 0; i < max_tanks; i++) {
                            if (tank1_status[i] == 1 && tank1_x[i] == x && tank1_y[i] == y) {
                                glyph = GLYPH_TANK1;
                                break;
                            }
                        }
                    }
                    if (!glyph) {
                        for (int64_t i = 0; i < max_towers3; i++) {
                            if (tower3_status[i] == 1 && tower3_x[i] == x && tower3_y[i] == y) {
                                glyph = GLYPH_TOWER3;
                                break;
                            }
                        }
                    }
                    if (!glyph) {
                        for (int64_t i = 0; i < max_towers2; i++) {
                            if (tower2_status[i] == 1 && tower2_x[i] == x && tower2_y[i] == y) {
                                glyph = GLYPH_TOWER2;
                                break;
                            }
                        }
                    }
                    if (!glyph) {
                        for (int64_t i = 0; i < max_towers1; i++) {
                            if (tower1_status[i] == 1 && tower1_x[i] == x && tower1_y[i] == y) {
                                glyph = GLYPH_TOWER1;
                                break;
                            }
                        }
                    }
                    if (!glyph) {
                        for (int64_t i = 0; i < max_walls; i++) {
                            if (wall_status[i] == 1 && wall_x[i] == x && wall_y[i] == y) {
                                glyph = GLYPH_WALL;
                                break;
                            }
                        }
                    }
                    if (!glyph) {
                        for (int64_t i = 0; i < max_zombies; i++) {
                            if (zombie_status[i] == 1 && zombie_x[i] == x && zombie_y[i] == y) {
                                glyph = GLYPH_ZOMBIE;
                                break;
                            }
                        }
                    }
                    if (!glyph) {
                        if (is_player_border) {
                            fg = FG_FENCE;
                            glyph = get_inner_fence_glyph(x, y);
                        } else if (is_range_border) {
                            fg = FG_RANGE_DOT;
                            glyph = GLYPH_DOT;
                        } else if (is_spawn_area) {
                            fg = FG_SPAWN_DOT;
                            glyph = GLYPH_DOT;
                        } else {
                            fg = arena_dot;
                            glyph = GLYPH_DOT;
                        }
                    }
                }

                if (bg != cur_bg) {
                    buf_append(frame, sizeof(frame), &pos, "%s", bg);
                    cur_bg = bg;
                }
                if (fg != NULL && fg != cur_fg) {
                    buf_append(frame, sizeof(frame), &pos, "%s", fg);
                    cur_fg = fg;
                }
                buf_append(frame, sizeof(frame), &pos, "%s", glyph);
            }

            buf_append(frame, sizeof(frame), &pos, BG_RESET);
            render_side_panel_row(frame, sizeof(frame), &pos, (int)(y - (view_min - 1)),
                                  active_towers1, max_towers1,
                                  active_towers2, max_towers2,
                                  active_towers3, max_towers3,
                                  active_walls,   max_walls,
                                  active_zombies, max_zombies,
                                  active_chasers, max_chasers,
                                  active_flyers,  max_flyers,
                                  active_tanks,   max_tanks);
            buf_append(frame, sizeof(frame), &pos, "\033[K\n");
        }

        render_bottom_huds(frame, sizeof(frame), &pos, view_min, view_max, phase);

        if (game_over) {
            render_game_over_overlay(frame, sizeof(frame), &pos, view_min, view_max);
        }

        buf_append(frame, sizeof(frame), &pos, "\033[?2026l");

        write_all(STDOUT_FILENO, frame, pos);
        usleep(16666);
    }
}