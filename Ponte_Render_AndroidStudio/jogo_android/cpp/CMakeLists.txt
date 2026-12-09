cmake_minimum_required(VERSION 3.22.1)
project("teste0" LANGUAGES C CXX ASM)

# Os três arquivos em assembly viram a biblioteca libteste0.so
#   game.s   -> ponte JNI, thread do jogo, toques e joysticks
#   logic.s  -> regras do jogo
#   render.s -> desenho pixel a pixel
add_library(${CMAKE_PROJECT_NAME} SHARED
        game.s
        logic.s
        render.s)

# android = ANativeWindow_*, log = __android_log_print (pthread e relógio
# já vêm na libc do Android)
target_link_libraries(${CMAKE_PROJECT_NAME}
        android
        log)

# Sem isto o CMake não gera o .so quando só há arquivos .s
set_target_properties(${CMAKE_PROJECT_NAME} PROPERTIES LINKER_LANGUAGE C)
