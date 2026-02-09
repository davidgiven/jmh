export OBJ = .obj

OBJFW_FLAGS = --package ObjFWTLS --arc
export CC = clang
export CFLAGS := -g -O0 -Wall \
    $(shell objfw-config $(OBJFW_FLAGS) --cflags --cppflags --objcflags)
export LDFLAGS := $(shell objfw-config $(OBJFW_FLAGS) --ldflags --libs)

.PHONY: all
all: +all
	
include build/ab.mk
