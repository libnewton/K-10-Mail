package net.thunderbird.feature.navigation.drawer.siderail.ui.account

import androidx.compose.ui.test.junit4.StateRestorationTester
import app.k9mail.core.ui.compose.testing.ComposeTest
import kotlin.test.Test
import kotlinx.collections.immutable.persistentListOf
import net.thunderbird.components.ui.bolt.theme.thunderbird.ThunderbirdBoltTheme
import net.thunderbird.feature.navigation.drawer.siderail.ui.FakeData

internal class AccountListKtTest : ComposeTest() {

    @Test
    fun `account list state should survive being saved and restored`() {
        // Arrange
        val stateRestorationTester = StateRestorationTester(composeTestRule)
        stateRestorationTester.setContent {
            ThunderbirdBoltTheme {
                AccountList(
                    accounts = persistentListOf(FakeData.DISPLAY_ACCOUNT),
                    selectedAccount = null,
                    onAccountClick = {},
                    onSyncAllAccountsClick = {},
                    onSettingsClick = {},
                )
            }
        }

        // Act: item keys must be storable in a Bundle, otherwise saving the list state crashes
        stateRestorationTester.emulateSavedInstanceStateRestore()
    }
}
