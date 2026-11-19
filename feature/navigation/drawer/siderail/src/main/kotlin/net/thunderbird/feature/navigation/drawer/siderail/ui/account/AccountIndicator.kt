package net.thunderbird.feature.navigation.drawer.siderail.ui.account

import androidx.compose.foundation.layout.defaultMinSize
import androidx.compose.foundation.layout.width
import androidx.compose.runtime.Composable
import androidx.compose.ui.Modifier
import net.thunderbird.components.ui.bolt.atom.Surface
import net.thunderbird.components.ui.bolt.theme.BoltTheme

@Composable
internal fun AccountIndicator(
    accountColor: Int,
    modifier: Modifier = Modifier,
) {
    Surface(
        modifier = modifier
            .width(BoltTheme.spacings.half)
            .defaultMinSize(
                minHeight = BoltTheme.spacings.default,
            ),
        color = calculateAccountColor(accountColor),
        shape = BoltTheme.shapes.medium,
    ) {}
}
