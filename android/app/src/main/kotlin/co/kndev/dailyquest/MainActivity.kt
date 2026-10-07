package co.kndev.dailyquest

import android.os.Bundle
import androidx.activity.ComponentActivity
import androidx.activity.compose.setContent
import androidx.activity.enableEdgeToEdge
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.Surface
import androidx.compose.runtime.Composable
import androidx.compose.ui.Modifier
import androidx.compose.ui.tooling.preview.Preview

class MainActivity : ComponentActivity() {
    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        enableEdgeToEdge()
        setContent { DailyQuestApp() }
    }
}

@Composable
private fun DailyQuestApp() {
    MaterialTheme {
        Surface(modifier = Modifier.fillMaxSize()) {}
    }
}

@Preview
@Composable
private fun DailyQuestAppPreview() {
    DailyQuestApp()
}
