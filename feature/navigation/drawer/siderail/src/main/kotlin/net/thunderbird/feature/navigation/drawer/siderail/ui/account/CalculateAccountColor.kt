package net.thunderbird.feature.navigation.drawer.siderail.ui.account

import androidx.compose.runtime.Composable
import androidx.compose.ui.graphics.Color
import net.thunderbird.components.ui.bolt.theme.BoltTheme
import net.thunderbird.components.ui.bolt.theme.toHarmonizedColor

@Composable
internal fun calculateAccountColor(accountColor: Int): Color {
    return if (accountColor == 0) {
        BoltTheme.colors.primary
    } else {
        Color(accountColor).toHarmonizedColor(BoltTheme.colors.surface)
    }
}
