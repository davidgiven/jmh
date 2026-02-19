OBJ = .obj

COMMON_LIBS = \
	-lib mconsole

JS_LIBS =

CPP_LIBS =

SRCS = \
	$(shell find src tests -name "*.hx")

all: jmh

.PHONY: clean
clean:
	rm -rf $(OBJ) .haxelib

jmh: $(OBJ)/build
	cp $(OBJ)/Main-debug $@-debug
	cp $(OBJ)/Main $@

$(OBJ)/build: build.hxml .haxelib $(SRCS)
	haxe build.hxml
	touch $@

.haxelib:
	haxelib newrepo
	haxelib install hxcpp
	haxelib install tink_cli
	haxelib install thx.core
	haxelib install utest
	haxelib install scopes

