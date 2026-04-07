# Hill Climb Racing QNX - Requirements & Build Guide

## Project Overview
Hill Climb Racing 2D game for QNX 8.0 on Raspberry Pi 5 (aarch64)
- **No SDL2** - Uses QNX Screen API directly
- Software rendering with CPU framebuffer
- Main character: Orange tabby cat driver

---

## System Requirements

### Development Machine (Windows)
- **QNX SDK**: QNX Software Development Platform 8.0
  - Location: `D:\qnx800_4\` (or your installation path)
  - Must have `qnxsdp-env.bat` for setting up build environment
  - Cross-compiler: `aarch64-unknown-nto-qnx8.0.0-g++`

### Target Device (Raspberry Pi 5)
- **OS**: QNX 8.0 for aarch64
- **User**: `qnxuser` (or your configured user)
- **IP Address**: 192.168.0.108 (update in Makefile for your network)
- **Libraries Required**: 
  - `libscreen.so` (QNX Screen graphics library)
  - Standard QNX system libraries

### Network Tools
- **SCP** with MAC algorithm support: `hmac-sha2-256`
- **SSH** access to Raspberry Pi

---

## Errors Encountered & Solutions

### 1. **Compilation Error: `Uint8` Not Declared**
**Problem:**
```
main.cpp:1572:13: error: 'Uint8' was not declared in this scope
```

**Cause:** Code used SDL2 type `Uint8` but project doesn't use SDL2

**Fix:** Replace with standard C++ type
```cpp
// Before:
Uint8 a = (Uint8)(255 * alpha);

// After:
uint8_t a = (uint8_t)(255 * alpha);
```

**Prevention:** Always use standard C++ types (`uint8_t`, `uint16_t`, etc.) unless using a specific library

---

### 2. **Runtime Issue: Cat Character Not Visible**
**Problem:** Game compiled and ran but cat driver was invisible

**Cause:** Cat was positioned INSIDE the solid cabin fill area, so the cabin was drawn over the cat
```cpp
V2 catC = ls(8.0f, -(BODY_H * 1.85f));  // Inside cabin
```

**Fix:** Moved cat higher (more negative Y) to appear above cabin
```cpp
V2 catC = ls(8.0f, -(BODY_H * 2.3f));  // Above cabin
```

**Prevention:** 
- When drawing overlapping elements, draw background elements first, foreground last
- Check coordinate calculations against element boundaries
- For screen-space rendering, remember: negative Y = up, positive Y = down

---

### 3. **Linker Error: Cannot Find SDL2 Libraries**
**Problem:**
```
cannot find -lSDL2: No such file or directory
cannot find -lSDL2_ttf: No such file or directory
```

**Cause:** Makefile had SDL2 dependencies but code uses QNX Screen API only

**Fix:** Remove SDL2 linker flags
```makefile
# Before:
LDFLAGS_QNX = -L$(SDL2_LIB) -lSDL2 -lSDL2_ttf -lscreen -lEGL -lGLESv2 -lsocket

# After:
LDFLAGS_QNX = -lscreen
```

**Prevention:** 
- Match Makefile dependencies to actual code requirements
- Only link libraries that are actually used
- Document dependencies clearly

---

### 4. **Makefile Error: Unicode Characters in Echo**
**Problem:**
```
echo "✓ QNX aarch64: ..." : command not found
make: *** Error 127
```

**Cause:** QNX shell couldn't handle UTF-8 unicode characters (✓) in echo commands

**Fix:** Use ASCII-only messages
```makefile
# Before:
@echo "✓ QNX aarch64: $@"

# After:
@echo "QNX aarch64 binary built: $@"
```

**Prevention:** Stick to ASCII in Makefiles for cross-platform compatibility

---

### 5. **Makefile Structure Issues**
**Problem:** Makefile expected `src/main.cpp` and `build/` directory

**Fix:** Updated paths for flat structure
```makefile
SRCS = main.cpp          # Not src/main.cpp
BUILD_DIR = .            # Current directory, not build/
```

---

## Build Instructions

### Step 1: Set Up QNX Environment
```cmd
cd c:\Users\Latitude\Downloads\rimsha_qnx
call D:\qnx800_4\qnxsdp-env.bat
```

### Step 2: Compile
```cmd
make
```
This creates `hill_climb_new` executable

### Step 3: Deploy to Pi
```cmd
make deploy
```
Or manually:
```cmd
scp -o MACs=hmac-sha2-256 hill_climb_new qnxuser@192.168.0.108:~/
```

### Step 4: Run on Pi
```bash
chmod +x ~/hill_climb_new
~/hill_climb_new
```

---

## Game Controls
- **D** / **RIGHT** → Gas (accelerate)
- **A** / **LEFT** → Brake / reverse
- **R** → Restart (after crash)
- **ESC** → Quit

---

## Project Structure
```
rimsha_qnx/
├── main.cpp           # Main game source (QNX Screen API)
├── Makefile           # Build and deploy configuration
├── GUIDE.md           # Original guide
└── REQUIREMENTS.md    # This file
```

---

## Key Code Details

### Graphics System
- **API**: QNX Screen (`screen_*` functions)
- **Format**: RGBX8888 (32-bit color)
- **Resolution**: 1280x720
- **Rendering**: Software (CPU framebuffer), double-buffered

### Main Character - Cat Driver
Located in `main.cpp` at line ~1387-1456:
- Orange tabby cat with green eyes
- Sits in cabin, pokes head above roof
- Has whiskers, ears, nose, and paws on steering wheel
- Position: `(8.0f, -(BODY_H * 2.3f))` in local car space

### Physics Constants
- Gravity: 380.0 px/s²
- Wheel radius: 28.0 px
- Engine force: 11000.0 units
- Suspension: Spring-damper system

---

## Troubleshooting

### "Cat not visible"
- Ensure you're running the NEW compiled version (`hill_climb_new`)
- Old version (`hill_climb`) doesn't have cat
- Check cat Y position is above cabin (line 1390)

### "Command not found" on Pi
- Add `./` prefix: `./hill_climb_new`
- Or ensure file has execute permissions: `chmod +x hill_climb_new`

### Compilation fails
- Verify QNX environment: `echo %QNX_HOST%` should show SDK path
- Check compiler exists: `where aarch64-unknown-nto-qnx8.0.0-g++`
- Ensure no SDL2 references in code or Makefile

### SCP connection issues
- Verify Pi IP: `ping 192.168.0.108`
- Test SSH first: `ssh qnxuser@192.168.0.108`
- Use MAC algorithm: `-o MACs=hmac-sha2-256`

---

## Future Development Checklist

When modifying this project:

1. **Code Changes**
   - [ ] Use standard C++ types (uint8_t, not Uint8)
   - [ ] Check drawing order (background → foreground)
   - [ ] Test coordinate calculations against boundaries

2. **Build System**
   - [ ] Update Makefile if adding new dependencies
   - [ ] Only link libraries actually used in code
   - [ ] Use ASCII-only in build scripts

3. **Testing**
   - [ ] Compile on dev machine
   - [ ] Deploy to Pi
   - [ ] Verify visual elements render correctly
   - [ ] Test game controls

4. **Documentation**
   - [ ] Update REQUIREMENTS.md if dependencies change
   - [ ] Document new features or controls
   - [ ] Note any platform-specific issues

---

## Version Info
- **QNX SDK**: 8.0 (qnx800_4)
- **Target**: aarch64le (Raspberry Pi 5)
- **Compiler**: aarch64-unknown-nto-qnx8.0.0-g++
- **Language**: C++17
- **Last Updated**: 2026-04-06
