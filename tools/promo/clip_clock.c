// The clock of a clip (tools/promo/make_weekly.py builds it and preloads it into Godot): while a clip is taken, what
// asks the machine's clock (Time.get_ticks_msec: a beast's flinch and fall, wings, a float on the water, a gesture)
// sees the clip's own time, a frame of it a frame drawn, however long the drawing takes here. Without it such things
// ran ten times too fast in the videos. tools/shot.gd writes the frame's number (int64, from 1; 0: the clip is over)
// into the file $CLIP_CLOCK names; $CLIP_FPS is the clip's frames a second.
//     gcc -O2 -shared -fPIC -o clip_clock.so clip_clock.c -ldl
#define _GNU_SOURCE
#include <fcntl.h>
#include <link.h>
#include <pthread.h>
#include <stdint.h>
#include <stdlib.h>
#include <sys/mman.h>
#include <sys/syscall.h>
#include <time.h>
#include <unistd.h>

// Within a frame the clock still goes on, at this share of its pace, for what works "so many milliseconds a frame".
#define WITHIN 0.03

static volatile int64_t *frame_no;
static int64_t frame_ns = 1000000000 / 24;
static uintptr_t game_from, game_to;
static pthread_mutex_t lock = PTHREAD_MUTEX_INITIALIZER;
// The frame the clock is in, the machine's time as it began and the time shown then; how far the shown time is behind.
static int64_t at_frame, real_from, shown_from, shown_last, behind;

static int64_t now_of(clockid_t id) {
	struct timespec t;
	syscall(SYS_clock_gettime, id, &t);
	return t.tv_sec * 1000000000LL + t.tv_nsec;
}

static int find_game(struct dl_phdr_info *info, size_t size, void *data) {
	for (int i = 0; i < info->dlpi_phnum; i++) {
		const ElfW(Phdr) *p = &info->dlpi_phdr[i];
		if (p->p_type == PT_LOAD && (p->p_flags & PF_X)) {
			game_from = info->dlpi_addr + p->p_vaddr;
			game_to = game_from + p->p_memsz;
		}
	}
	return 1; // The first is the program itself.
}

__attribute__((constructor)) static void begin(void) {
	const char *path = getenv("CLIP_CLOCK"), *fps = getenv("CLIP_FPS");
	if (!path)
		return;
	if (fps && atof(fps) > 0.0)
		frame_ns = (int64_t)(1000000000.0 / atof(fps));
	int fd = open(path, O_RDWR | O_CREAT, 0600);
	if (fd < 0 || ftruncate(fd, 8) != 0)
		return;
	void *m = mmap(NULL, 8, PROT_READ, MAP_SHARED, fd, 0);
	close(fd);
	dl_iterate_phdr(find_game, NULL);
	if (m != MAP_FAILED)
		frame_no = m;
}

int clock_gettime(clockid_t id, struct timespec *out) {
	uintptr_t from = (uintptr_t)__builtin_return_address(0);
	// Only the game's own asking for the running clock: the graphics driver and the system keep the machine's.
	if (!frame_no || (id != CLOCK_MONOTONIC && id != CLOCK_MONOTONIC_RAW) || from < game_from || from >= game_to)
		return syscall(SYS_clock_gettime, id, out);
	int64_t real = now_of(id), shown;
	pthread_mutex_lock(&lock);
	int64_t n = *frame_no;
	if (n <= 0) {
		at_frame = 0;
		shown = real - behind;
	} else {
		if (at_frame == 0) {
			shown_from = real - behind;
			real_from = real;
		} else if (n != at_frame) {
			shown_from += (n - at_frame) * frame_ns;
			real_from = real;
		}
		at_frame = n;
		shown = shown_from + (int64_t)((real - real_from) * WITHIN);
		behind = real - shown;
	}
	if (shown < shown_last)
		shown = shown_last;
	shown_last = shown;
	pthread_mutex_unlock(&lock);
	out->tv_sec = shown / 1000000000;
	out->tv_nsec = shown % 1000000000;
	return 0;
}
