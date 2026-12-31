package com.remindly.app

import android.graphics.drawable.ColorDrawable
import android.util.TypedValue
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.embedding.engine.renderer.FlutterUiDisplayListener

class MainActivity : FlutterActivity() {
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        // NormalTheme keeps the launch screen behind the app until Flutter's
        // first frame. Later it would show when the keyboard opens or the
        // phone is turned, so the usual color goes back then.
        flutterEngine.renderer.addIsDisplayingFlutterUiListener(object : FlutterUiDisplayListener {
            override fun onFlutterUiDisplayed() {
                flutterEngine.renderer.removeIsDisplayingFlutterUiListener(this)
                val color = TypedValue()
                if (theme.resolveAttribute(android.R.attr.colorBackground, color, true)) {
                    window.setBackgroundDrawable(ColorDrawable(color.data))
                }
            }

            override fun onFlutterUiNoLongerDisplayed() {}
        })
    }
}
