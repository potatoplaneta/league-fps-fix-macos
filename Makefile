APP := build/League FPS Fix.app
CONTENTS := $(APP)/Contents
BINARY := $(CONTENTS)/MacOS/LeagueFPSFix
SOURCES := $(wildcard Sources/*.m)
HEADERS := $(wildcard Sources/*.h)
RESOURCES := Resources/Info.plist Resources/Credits.rtf build/AppIcon.icns LICENSE
SIGNATURE := build/League\ FPS\ Fix.app/Contents/_CodeSignature/CodeResources
FLAGS := -arch arm64 -arch x86_64 -mmacosx-version-min=14.0 -fobjc-arc -O2 -Wall -Wextra
FRAMEWORKS := -framework AppKit -framework CoreGraphics -framework ColorSync -framework ServiceManagement

.PHONY: all run check zip clean
all: $(SIGNATURE)

$(SIGNATURE): $(SOURCES) $(HEADERS) $(RESOURCES) Makefile
	mkdir -p "$(CONTENTS)/MacOS" "$(CONTENTS)/Resources"
	cp Resources/Info.plist "$(CONTENTS)/Info.plist"
	cp build/AppIcon.icns Resources/Credits.rtf LICENSE "$(CONTENTS)/Resources/"
	xcrun clang $(FLAGS) $(SOURCES) $(FRAMEWORKS) -o "$(BINARY)"
	codesign --force --sign - "$(APP)"

build/AppIcon.icns: Resources/AppIcon.png
	mkdir -p build/AppIcon.iconset
	@set -e; for size in 16 32 128 256 512; do \
		base="build/AppIcon.iconset/icon_$${size}x$${size}"; \
		sips -z $$size $$size "$<" --out "$$base.png" >/dev/null; \
		sips -z $$((size * 2)) $$((size * 2)) "$<" --out "$$base@2x.png" >/dev/null; \
	done
	iconutil --convert icns build/AppIcon.iconset --output "$@"

run: all
	open "$(APP)"

check: all
	plutil -lint "$(CONTENTS)/Info.plist"
	codesign --verify --strict --all-architectures "$(APP)"
	xcrun lipo "$(BINARY)" -verify_arch arm64
	xcrun lipo "$(BINARY)" -verify_arch x86_64

zip: check
	ditto -c -k --keepParent --norsrc "$(APP)" build/League-FPS-Fix.zip

clean:
	rm -rf build
