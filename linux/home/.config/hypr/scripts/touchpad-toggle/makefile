CC = gcc

# Fully optimized CFLAGS
CFLAGS = -Wall -Wextra -O3 -flto -march=native -mtune=native -pipe -DNDEBUG $(PKG_CFLAGS)

# Fully optimized LDFLAGS
# Note: -flto must be passed to the linker as well
LDFLAGS = -flto -Wl,-O1 -Wl,--as-needed -Wl,--strip-all $(PKG_LDFLAGS)

TARGET = touchpad-toggle
SRC = src/main.c

.PHONY: all clean install

all: $(TARGET)

$(TARGET): $(SRC)
	$(CC) $(CFLAGS) -o $(TARGET) $(SRC) $(LDFLAGS)

clean:
	rm -f $(TARGET)

install: $(TARGET)
	install -m 755 $(TARGET) /usr/local/bin/$(TARGET)
