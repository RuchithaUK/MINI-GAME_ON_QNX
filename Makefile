# ─────────────────────────────────────────────────────────────────────────────
# Hill Climb Racing 2D  |  QNX 8.0  |  Raspberry Pi 5 (aarch64)
# ─────────────────────────────────────────────────────────────────────────────
# Quick start:
#   source /path/to/qnx800/qnxsdp-env.sh
#   make              → cross-compile for QNX aarch64
#   make native       → build on Linux dev machine (needs libsdl2-dev)
#   make deploy       → scp to Pi (set PIHOST)
#   make clean
# ─────────────────────────────────────────────────────────────────────────────

PIHOST  ?= qnxuser@192.168.0.108
PIPATH  ?= /home/qnxuser

QNX_HOST   ?= $(QNX_HOST)
QNX_TARGET ?= $(QNX_TARGET)
SYSROOT     = $(QNX_TARGET)/aarch64le
CXX_QNX     = $(QNX_HOST)/usr/bin/aarch64-unknown-nto-qnx8.0.0-g++

SDL2_INC = $(SYSROOT)/usr/local/include/SDL2
SDL2_LIB = $(SYSROOT)/usr/local/lib

CXXFLAGS_QNX = \
	-std=c++17 -O2 -Wall -Wextra \
	--sysroot=$(SYSROOT) \
	-D_QNX_SOURCE

LDFLAGS_QNX = \
	-lscreen

CXX_NAT     = g++
CXXFLAGS_NAT= -std=c++17 -O2 -Wall $(shell sdl2-config --cflags)
LDFLAGS_NAT = $(shell sdl2-config --libs) -lSDL2_ttf

TARGET    = hill_climb_new
SRCS      = main.cpp
BUILD_DIR = .

.PHONY: all native clean deploy check-env

all: check-env $(TARGET)

check-env:
	@test -n "$(QNX_HOST)"   || (echo "ERROR: source qnxsdp-env.sh first"; exit 1)
	@test -n "$(QNX_TARGET)" || (echo "ERROR: source qnxsdp-env.sh first"; exit 1)

$(TARGET): $(SRCS)
	$(CXX_QNX) $(CXXFLAGS_QNX) -o $@ $(SRCS) $(LDFLAGS_QNX)
	@echo "QNX aarch64 binary built: $@"

native: $(SRCS) | $(BUILD_DIR)
	$(CXX_NAT) $(CXXFLAGS_NAT) -o $(BUILD_DIR)/$(TARGET)_native $(SRCS) $(LDFLAGS_NAT)
	@echo "✓ Native binary: $(BUILD_DIR)/$(TARGET)_native"

$(BUILD_DIR):
	mkdir -p $@

deploy: $(TARGET)
	scp -o MACs=hmac-sha2-256 $(TARGET) $(PIHOST):$(PIPATH)/
	@echo "Deployed to $(PIHOST):$(PIPATH)/$(TARGET)"
	@echo "On Pi run: chmod +x $(PIPATH)/$(TARGET) && $(PIPATH)/$(TARGET)"

clean:
	rm -f $(TARGET)
