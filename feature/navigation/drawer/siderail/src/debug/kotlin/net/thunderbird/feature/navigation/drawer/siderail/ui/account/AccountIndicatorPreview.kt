package net.thunderbird.feature.navigation.drawer.siderail.ui.account

import androidx.compose.foundation.layout.height
import androidx.compose.runtime.Composable
import androidx.compose.ui.Modifier
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.toArgb
import androidx.compose.ui.tooling.preview.Preview
import net.thunderbird.components.ui.bolt.PreviewWithThemes
import net.thunderbird.components.ui.bolt.theme.BoltTheme

@Composable
@Preview(showBackground = true)
internal fun AccountIndicatorPreview() {
    PreviewWithThemes {
        AccountIndicator(
            accountColor = 0,
            modifier = Modifier.height(BoltTheme.spacings.double),
        )
    }
}

@Composable
@Preview(showBackground = true)
internal fun AccountIndicatorPreviewWithYellowAccountColor() {
    PreviewWithThemes {
        AccountIndicator(
            accountColor = Color.Yellow.toArgb(),
            modifier = Modifier.height(BoltTheme.spacings.double),
        )
    }
}

@Composable
@Preview(showBackground = true)
internal fun AccountIndicatorPreviewWithGrayAccountColor() {
    PreviewWithThemes {
        AccountIndicator(
            accountColor = Color.Gray.toArgb(),
            modifier = Modifier.height(BoltTheme.spacings.double),
        )
    }
}
