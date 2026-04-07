# Hill Climb Racing 2D — Complete Project Guide
### QNX 8.0 · Raspberry Pi 5 · C++17 · SDL2 · Keyboard Input

---

## 1. Gameplay

| Key | Action |
|-----|--------|
| RIGHT / D | Gas — accelerate forward |
| LEFT  / A | Brake / reverse |
| R         | Restart after crash |
| ESC       | Quit |

**Goal:** Drive as far as possible over endless procedurally generated hills.
Collect **gold coins** for score and **green fuel canisters** to keep going.
Flip upside-down for more than 2 seconds and it's game over.

---

## 2. How the Physics Works (Arcade Style)

Even though it's "arcade", the feel is grounded in real simulation ideas:

```
Each wheel has:
  ├─ Angular velocity  (spins faster with gas, slows on brake)
  ├─ Suspension spring (pushes car up when wheel compresses)
  ├─ Suspension damper (stops bouncing, absorbs bumps)
  └─ Traction force    (wheel spin → forward push via slip model)

Car body has:
  ├─ Linear velocity   (x/y, affected by traction + gravity)
  └─ Angular velocity  (body rotates with slope torque)
```

**Spring/damper suspension** — when a wheel hits the ground, the spring constant
`SUSPENSION_K = 2400` pushes the body upward proportional to compression.
The damper `SUSPENSION_D = 120` resists rapid changes, giving a smooth ride
over bumpy terrain rather than jittery bouncing.

**Traction / slip model** — the difference between the wheel's surface speed
(`angVel × radius`) and the car's forward speed is the "slip". This slip
multiplied by `TRACTION = 82` becomes the forward force on the car body.
On a steep hill with a spinning wheel, slip is high → strong push.
On flat ground at cruising speed, slip is low → gentle maintenance force.

**Flip detection** — `car.ang` accumulates over time. When `|fmod(ang, 2π)|`
falls in the range `(1.75, 2π − 1.75)` the car is upside-down. A 2.2-second
countdown triggers game over.

---

## 3. Code Architecture

```
main()
└── Game::init()
    ├── SDL2 init (video + events)
    ├── Renderer setup (ACCELERATED + PRESENTVSYNC)
    ├── Font search (QNX path first, then Linux fallbacks)
    └── reset() → terrain + car + pickups initialised

Game::run()  ← main loop, delta-time capped at 50ms
├── events()
│   └── SDL_KEYDOWN / KEYUP → kGas, kBrake booleans
├── update(dt)
│   ├── Car::update(dt, terrain, gas, brake)
│   │   ├── Fuel drain
│   │   ├── Wheel angular velocity (engine / brake torque)
│   │   ├── Gravity applied to vel.y
│   │   ├── resolveWheel() × 2  (rear + front)
│   │   │   ├── Suspension spring + damper impulse
│   │   │   ├── Traction force along surface tangent
│   │   │   └── Torque contribution to body rotation
│   │   ├── Integrate vel → pos,  angVel → ang
│   │   └── Flip timer check
│   ├── Terrain::ensure()  (generate chunks ahead, prune behind)
│   ├── Pickup spawn + collection (AABB radius check)
│   ├── Particle update + prune
│   └── Camera lerp follow
└── render()
    ├── drawSky()       gradient + 2-layer parallax hills
    ├── drawTerrain()   vertical-slice fill (dirt + grass strip)
    ├── Particles       alpha-faded squares
    ├── drawPickups()   bobbing coins + fuel canisters
    ├── Suspension arms lines
    ├── Wheel::draw()   tyre + spokes + hub
    ├── Car::draw()     scanline-filled body + cabin + glass
    ├── drawHUD()       fuel bar + distance + coins + speed
    └── drawGameOver()  overlay on crash
```

---

## 4. Terrain Generation

Terrain is **chunk-based and infinite**:

```cpp
// Each chunk generates CHUNK_PTS=6 points spaced CHUNK_W/6 apart
// Height delta per point: lcg(-55, +72) * (1 + chunkIndex * 0.035)
//                                          ↑ hills get steeper over time
// Total height clamped to [-1600, +220] px
```

The first `START_FLAT = 5` chunks are forced flat — giving the player a
running start before the hills begin. From chunk 5 onward, steepness
scales with distance driven.

`Terrain::ensure(worldX)` is called every frame. It generates new chunks
whenever the car gets within `AHEAD_CHUNKS/2` chunks of the frontier,
and prunes points more than 4 chunks behind.

`heightAt(x)` and `normalAt(x)` do linear interpolation between the
bracketing terrain points, giving smooth sub-point precision.

---

## 5. Camera

```cpp
float tx = car.pos.x - SCR_W * 0.35f;   // car at 35% from left
float ty = car.pos.y - SCR_H * 0.55f;   // car slightly above centre

cam.x = lerp(cam.x, tx, 8 * dt);  // fast horizontal follow
cam.y = lerp(cam.y, ty, 5 * dt);  // slower vertical (less jarring)
```

The horizontal multiplier is higher (8) so the car never runs ahead of the
camera. The vertical multiplier is lower (5) so the camera doesn't snap
aggressively when cresting a hill.

---

## 6. Tuning the Feel

All physics constants are at the top of `main.cpp`. Key ones to tweak:

| Constant | Effect | Try increasing | Try decreasing |
|----------|--------|----------------|----------------|
| `ENGINE_TORQUE` | Acceleration | Faster, wheelspins on steep hills | Sluggish climb |
| `GRAVITY` | Fall speed | Heavier feel, faster flips | Floaty jumps |
| `SUSPENSION_K` | Spring stiffness | Stiffer ride, less body lean | Soft/bouncy |
| `SUSPENSION_D` | Damping | Smoother bumps | Oscillates wildly |
| `TRACTION` | Grip | Less slip, more control | Wheelspin fun |
| `FLIP_LIMIT` | Time to game over upside-down | More recovery time | Punishing |
| `FUEL_THROTTLE` | Fuel drain rate | More pressure | More relaxed |

---

## 7. QNX 8.0 Setup

### 7.1 Prerequisites

Same SDL2 cross-compile steps as the Temple Run project.
If you haven't done this yet:

```bash
# Source QNX environment
source /path/to/qnx800/qnxsdp-env.sh

# Cross-compile SDL2 for QNX aarch64
git clone https://github.com/libsdl-org/SDL.git --branch SDL2 --depth 1
cd SDL
./configure \
    --host=aarch64-unknown-nto-qnx8.0.0 \
    --prefix=$QNX_TARGET/aarch64le/usr/local \
    CC=$QNX_HOST/usr/bin/aarch64-unknown-nto-qnx8.0.0-gcc \
    CXX=$QNX_HOST/usr/bin/aarch64-unknown-nto-qnx8.0.0-g++ \
    CFLAGS="--sysroot=$QNX_TARGET/aarch64le -D_QNX_SOURCE" \
    --enable-video-screen --enable-joystick --disable-audio
make -j$(nproc) && make install

# Cross-compile SDL2_ttf
git clone https://github.com/libsdl-org/SDL_ttf.git --branch SDL2 --depth 1
cd SDL_ttf
./configure \
    --host=aarch64-unknown-nto-qnx8.0.0 \
    --prefix=$QNX_TARGET/aarch64le/usr/local \
    --with-sdl-prefix=$QNX_TARGET/aarch64le/usr/local \
    CC=$QNX_HOST/usr/bin/aarch64-unknown-nto-qnx8.0.0-gcc
make -j$(nproc) && make install
```

### 7.2 Font on the Pi

```bash
scp /usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf \
    root@192.168.1.100:/usr/fonts/font1/ttf-dejavu-ttf/
```

---

## 8. Build & Deploy

```bash
# Test on your laptop first (Linux, needs libsdl2-dev libsdl2-ttf-dev)
make native
./build/hill_climb_native

# Cross-compile for QNX
make

# Deploy to Pi
make deploy PIHOST=root@192.168.1.100

# Run on Pi
ssh root@192.168.1.100 "/tmp/hill_climb/hill_climb"
```

---

## 9. Hackathon Extension Ideas

| Feature | Implementation hint |
|---------|---------------------|
| Multiple vehicles | Extract `Car` config into a struct, load different mass/torque/wheel-gap presets |
| Engine sound | Add `SDL_mixer`, play a looping engine WAV, pitch-shift with `Mix_SetMusicPosition` |
| Boost pickup | New `PType::BOOST` that sets `ENGINE_TORQUE *= 3` for 3 seconds |
| Night mode | Dim sky to dark blue, add headlight cone (triangle from front of car) |
| High score file | `fopen("/tmp/hc_scores.txt","w")`, write dist + coins on game over |
| Checkpoint flags | Every 500m draw a flag, flash screen on passing |
| Obstacle rocks | Static circles on terrain the wheel physics can push against |
