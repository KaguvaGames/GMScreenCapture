// OpenGL helpers: drawing one texture over the surface GameMaker draws to without disturbing GameMaker's state. Works in legacy (2.1) and core (3.2+) contexts. Every function needs a current context.
#pragma once

#include "gsc_core.h"

#ifdef __APPLE__
#include <OpenGL/gl3.h>
#else
#define GL_GLEXT_PROTOTYPES
#include <GL/gl.h>
#include <GL/glext.h>
#endif

namespace gsc::gl
{
// A texture: GL_TEXTURE_2D or GL_TEXTURE_RECTANGLE
struct Tex
{
    GLuint id = 0;
    GLenum target = GL_TEXTURE_2D;
    int w = 0, h = 0;
};

// Draws a part of `src` (in pixels, row 0 is the picture's top) over the whole of the surface that is the target now
int blit(const Tex& src, const Rect& part);
// Fills `tex` (made when needed) with w x h pixels of 4 bytes, rows `pitch` bytes apart. format: GL_RGBA or GL_BGRA
int upload(Tex& tex, int w, int h, const void* pixels, GLenum format, int pitch);
void delete_texture(Tex& t);
}  // namespace gsc::gl
