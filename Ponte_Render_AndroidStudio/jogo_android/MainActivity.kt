package com.example.teste0

import android.annotation.SuppressLint
import android.app.Activity
import android.graphics.Rect
import android.os.Build
import android.os.Bundle
import android.view.MotionEvent
import android.view.Surface
import android.view.SurfaceHolder
import android.view.SurfaceView
import android.view.View
import android.view.WindowManager

// Kotlin mínimo: só cria a tela, repassa a Surface, o tamanho e os toques.
// Toda a lógica do jogo está em game.s, logic.s e render.s.
class MainActivity : Activity(), SurfaceHolder.Callback {

    companion object {
        init { System.loadLibrary("teste0") }
    }

    private external fun nativeStart(surface: Surface)
    private external fun nativeStop()
    private external fun nativeResize(width: Int, height: Int)
    private external fun nativeTouch(id: Int, x: Float, y: Float, action: Int)

    private lateinit var view: SurfaceView

    @SuppressLint("ClickableViewAccessibility")
    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        window.addFlags(WindowManager.LayoutParams.FLAG_KEEP_SCREEN_ON)
        // Usa também a área do furo da câmera (tela inteira em paisagem)
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.P) {
            val lp = window.attributes
            lp.layoutInDisplayCutoutMode =
                WindowManager.LayoutParams.LAYOUT_IN_DISPLAY_CUTOUT_MODE_SHORT_EDGES
            window.attributes = lp
        }
        view = SurfaceView(this)
        view.holder.addCallback(this)
        view.setOnTouchListener { _, e -> sendTouch(e); true }
        setContentView(view)
    }

    // Esconde barra de status e de navegação (tela cheia "imersiva")
    override fun onWindowFocusChanged(hasFocus: Boolean) {
        super.onWindowFocusChanged(hasFocus)
        if (hasFocus) {
            @Suppress("DEPRECATION")
            window.decorView.systemUiVisibility = (View.SYSTEM_UI_FLAG_IMMERSIVE_STICKY
                    or View.SYSTEM_UI_FLAG_FULLSCREEN
                    or View.SYSTEM_UI_FLAG_HIDE_NAVIGATION
                    or View.SYSTEM_UI_FLAG_LAYOUT_STABLE
                    or View.SYSTEM_UI_FLAG_LAYOUT_HIDE_NAVIGATION
                    or View.SYSTEM_UI_FLAG_LAYOUT_FULLSCREEN)
        }
    }

    override fun surfaceCreated(holder: SurfaceHolder) = nativeStart(holder.surface)

    override fun surfaceChanged(holder: SurfaceHolder, format: Int, w: Int, h: Int) {
        nativeResize(w, h)
        // Evita que arrastar a partir da borda acione o gesto de "voltar"
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
            view.systemGestureExclusionRects = listOf(Rect(0, 0, w, h))
        }
    }

    override fun surfaceDestroyed(holder: SurfaceHolder) = nativeStop()

    // Multitoque: cada dedo tem um id. Ações enviadas ao assembly:
    // 0 = encostou, 1 = soltou, 2 = arrastou, 3 = cancelado pelo sistema
    private fun sendTouch(e: MotionEvent) {
        when (e.actionMasked) {
            MotionEvent.ACTION_DOWN, MotionEvent.ACTION_POINTER_DOWN -> {
                val i = e.actionIndex
                nativeTouch(e.getPointerId(i), e.getX(i), e.getY(i), 0)
            }
            MotionEvent.ACTION_UP, MotionEvent.ACTION_POINTER_UP -> {
                val i = e.actionIndex
                nativeTouch(e.getPointerId(i), e.getX(i), e.getY(i), 1)
            }
            MotionEvent.ACTION_MOVE ->
                for (i in 0 until e.pointerCount)
                    nativeTouch(e.getPointerId(i), e.getX(i), e.getY(i), 2)
            MotionEvent.ACTION_CANCEL ->
                for (i in 0 until e.pointerCount)
                    nativeTouch(e.getPointerId(i), e.getX(i), e.getY(i), 3)
        }
    }
}
