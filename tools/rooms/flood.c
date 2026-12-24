/* Which finds share a space when every locked gate is shut?
 *
 * Fills a grid of 25 cm cells with the level's walls and gates, then floods the open cells from each find.
 * Reads commands on stdin, writes the answer on stdout; ../build_data.py runs it.
 *   T 9 floats          a wall triangle (cm)
 *   G 15 floats         a gate: centre, three unit axes, half sizes
 *   F x y z             a find
 * Answer: one line per find with its space (0 = no open cell near it), then per gate the spaces that touch it. */
#include <math.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>

#define CELL 25.0
#define N 64 /* cells per block side */
#define BX 128
typedef struct { uint8_t solid[N * N * N]; uint16_t *space; } Block;
static Block **blocks;
static double lo[3];
enum { WALL = 1, GATE = 2 };

static Block *block(int x, int y, int z, int make) {
    if (x < 0 || y < 0 || z < 0) return NULL;
    int a = x / N, b = y / N, c = z / N;
    if (a >= BX || b >= BX || c >= BX) return NULL;
    Block **p = &blocks[(a * BX + b) * BX + c];
    if (!*p && make) *p = calloc(1, sizeof(Block));
    return *p;
}
static int at(int x, int y, int z) { return ((x % N) * N + y % N) * N + z % N; }
static void fill(int x, int y, int z, int what) {
    Block *b = block(x, y, z, 1);
    if (b) b->solid[at(x, y, z)] |= what;
}

/* separating axis test of a triangle and a box (centre c, half size h) */
static int touches(double t[3][3], const double *c, const double *h) {
    double v[3][3], e[3][3];
    for (int i = 0; i < 3; i++) for (int k = 0; k < 3; k++) v[i][k] = t[i][k] - c[k];
    for (int k = 0; k < 3; k++) {
        double a = fmin(v[0][k], fmin(v[1][k], v[2][k])), b = fmax(v[0][k], fmax(v[1][k], v[2][k]));
        if (a > h[k] || b < -h[k]) return 0;
    }
    for (int i = 0; i < 3; i++) for (int k = 0; k < 3; k++) e[i][k] = v[(i + 1) % 3][k] - v[i][k];
    double n[3] = { e[0][1] * e[1][2] - e[0][2] * e[1][1], e[0][2] * e[1][0] - e[0][0] * e[1][2], e[0][0] * e[1][1] - e[0][1] * e[1][0] };
    double d = n[0] * v[0][0] + n[1] * v[0][1] + n[2] * v[0][2];
    if (fabs(d) > h[0] * fabs(n[0]) + h[1] * fabs(n[1]) + h[2] * fabs(n[2])) return 0;
    for (int i = 0; i < 3; i++) for (int k = 0; k < 3; k++) {
        double a[3] = { 0, 0, 0 };
        a[(k + 1) % 3] = -e[i][(k + 2) % 3]; a[(k + 2) % 3] = e[i][(k + 1) % 3];
        double r = h[0] * fabs(a[0]) + h[1] * fabs(a[1]) + h[2] * fabs(a[2]), mn = 1e30, mx = -1e30;
        for (int j = 0; j < 3; j++) {
            double p = a[0] * v[j][0] + a[1] * v[j][1] + a[2] * v[j][2];
            mn = fmin(mn, p); mx = fmax(mx, p);
        }
        if (mn > r || mx < -r) return 0;
    }
    return 1;
}
static void raster(double t[3][3], const int *a, const int *b) {
    double c[3], h[3]; int big = 0;
    for (int k = 0; k < 3; k++) {
        c[k] = lo[k] + (a[k] + b[k]) * 0.5 * CELL; h[k] = (b[k] - a[k]) * 0.5 * CELL;
        if (b[k] - a[k] > b[big] - a[big]) big = k;
    }
    if (!touches(t, c, h)) return;
    if (b[big] - a[big] == 1) { fill(a[0], a[1], a[2], WALL); return; }
    int m = (a[big] + b[big]) / 2, b1[3] = { b[0], b[1], b[2] }, a1[3] = { a[0], a[1], a[2] };
    b1[big] = m; a1[big] = m;
    raster(t, a, b1); raster(t, a1, b);
}

static const int D[6][3] = { { 1, 0, 0 }, { -1, 0, 0 }, { 0, 1, 0 }, { 0, -1, 0 }, { 0, 0, 1 }, { 0, 0, -1 } };
static int (*queue)[3]; static size_t cap;
/* Only blocks that hold some wall are flooded: floors and walls are joined, so that loses nothing but open sky. */
static int is_open(int x, int y, int z) {
    Block *b = block(x, y, z, 0);
    return b && !b->solid[at(x, y, z)];
}
static uint16_t space(int x, int y, int z) {
    Block *b = block(x, y, z, 0);
    return b && b->space ? b->space[at(x, y, z)] : 0;
}
static void mark(int x, int y, int z, uint16_t s) {
    Block *b = block(x, y, z, 0);
    if (!b->space) b->space = calloc(N * N * N, sizeof(uint16_t));
    b->space[at(x, y, z)] = s;
}
static size_t flood(int x, int y, int z, uint16_t s) {
    size_t head = 0, tail = 0, count = 1, room = cap;
    queue[tail][0] = x; queue[tail][1] = y; queue[tail++][2] = z; mark(x, y, z, s);
    while (head != tail) {
        int *q = queue[head]; int c[3] = { q[0], q[1], q[2] };
        head = (head + 1) % room;
        for (int i = 0; i < 6; i++) {
            int u = c[0] + D[i][0], v = c[1] + D[i][1], w = c[2] + D[i][2];
            if (!is_open(u, v, w) || space(u, v, w)) continue;
            mark(u, v, w, s); count++;
            queue[tail][0] = u; queue[tail][1] = v; queue[tail][2] = w; tail = (tail + 1) % room;
            if (tail == head) { fprintf(stderr, "queue full\n"); exit(1); }
        }
    }
    return count;
}

int main(void) {
    static double tri[4000000][9]; static double gate[1000][15]; static double find[10000][3];
    int nt = 0, ng = 0, nf = 0; char k[2]; double hi[3] = { -1e30, -1e30, -1e30 };
    lo[0] = lo[1] = lo[2] = 1e30;
    while (scanf("%1s", k) == 1) {
        int n = *k == 'T' ? 9 : *k == 'G' ? 15 : 3; double *p = *k == 'T' ? tri[nt++] : *k == 'G' ? gate[ng++] : find[nf++];
        for (int i = 0; i < n; i++) if (scanf("%lf", p + i) != 1) return 1;
        if (*k == 'T') for (int i = 0; i < 9; i++) { lo[i % 3] = fmin(lo[i % 3], p[i]); hi[i % 3] = fmax(hi[i % 3], p[i]); }
    }
    for (int i = 0; i < 3; i++) { lo[i] -= 4 * CELL; if ((hi[i] - lo[i]) / CELL / N >= BX) { fprintf(stderr, "level too large\n"); return 1; } }
    blocks = calloc((size_t)BX * BX * BX, sizeof *blocks); cap = 60000000; queue = malloc(cap * sizeof *queue);
    for (int i = 0; i < nt; i++) {
        double t[3][3]; int a[3], b[3]; memcpy(t, tri[i], sizeof t);
        for (int j = 0; j < 3; j++) {
            a[j] = (int)floor((fmin(t[0][j], fmin(t[1][j], t[2][j])) - lo[j]) / CELL);
            b[j] = (int)floor((fmax(t[0][j], fmax(t[1][j], t[2][j])) - lo[j]) / CELL) + 1;
        }
        raster(t, a, b);
    }
    for (int i = 0; i < ng; i++) {
        double *g = gate[i], r = sqrt(g[12] * g[12] + g[13] * g[13] + g[14] * g[14]) + CELL; int a[3], b[3];
        for (int j = 0; j < 3; j++) { a[j] = (int)((g[j] - r - lo[j]) / CELL); b[j] = (int)((g[j] + r - lo[j]) / CELL) + 1; }
        for (int x = a[0]; x < b[0]; x++) for (int y = a[1]; y < b[1]; y++) for (int z = a[2]; z < b[2]; z++) {
            double p[3] = { lo[0] + (x + .5) * CELL - g[0], lo[1] + (y + .5) * CELL - g[1], lo[2] + (z + .5) * CELL - g[2] }; int in = 1;
            for (int j = 0; j < 3; j++) if (fabs(p[0] * g[3 + 3 * j] + p[1] * g[4 + 3 * j] + p[2] * g[5 + 3 * j]) > g[12 + j] + CELL * .87) in = 0;
            if (in) fill(x, y, z, GATE);
        }
    }
    uint16_t next = 1;
    for (int i = 0; i < nf; i++) {
        int c[3], best[3], have = 0; double bd = 1e30;
        for (int j = 0; j < 3; j++) c[j] = (int)floor((find[i][j] - lo[j]) / CELL);
        for (int x = -8; x <= 8; x++) for (int y = -8; y <= 8; y++) for (int z = -4; z <= 10; z++) {
            double d = x * x + y * y + (z - 1) * (z - 1);
            if (d < bd && is_open(c[0] + x, c[1] + y, c[2] + z)) { bd = d; have = 1; best[0] = c[0] + x; best[1] = c[1] + y; best[2] = c[2] + z; }
        }
        if (!have) { puts("0 0"); continue; }
        uint16_t s = space(best[0], best[1], best[2]);
        if (!s) { s = next++; fprintf(stderr, "space %d: %zu cells\n", s, flood(best[0], best[1], best[2], s)); }
        printf("%d %.2f\n", s, sqrt(bd) * CELL / 100);
    }
    for (int i = 0; i < ng; i++) {
        double *g = gate[i], r = sqrt(g[12] * g[12] + g[13] * g[13] + g[14] * g[14]) + 6 * CELL; int a[3], b[3];
        size_t *n = calloc(65536, sizeof *n);
        for (int j = 0; j < 3; j++) { a[j] = (int)((g[j] - r - lo[j]) / CELL); b[j] = (int)((g[j] + r - lo[j]) / CELL) + 1; }
        for (int x = a[0]; x < b[0]; x++) for (int y = a[1]; y < b[1]; y++) for (int z = a[2]; z < b[2]; z++) {
            Block *q = block(x, y, z, 0);
            if (!q || !(q->solid[at(x, y, z)] & GATE)) continue;
            for (int k6 = 0; k6 < 6; k6++) n[space(x + D[k6][0], y + D[k6][1], z + D[k6][2])]++;
        }
        for (int s = 1; s < next; s++) if (n[s]) printf("%d:%zu ", s, n[s]);
        puts(""); free(n);
    }
    return 0;
}
