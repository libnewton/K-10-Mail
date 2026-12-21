package net.thunderbird.feature.navigation.drawer.siderail.ui

import androidx.compose.runtime.Composable
import androidx.compose.runtime.LaunchedEffect
import net.thunderbird.components.ui.bolt.molecule.PullToRefreshBox
import net.thunderbird.core.ui.contract.mvi.observe
import net.thunderbird.feature.account.AccountId
import net.thunderbird.feature.navigation.drawer.siderail.FolderDrawerState
import org.koin.compose.viewmodel.koinViewModel

@Composable
internal fun DrawerView(
    drawerState: FolderDrawerState,
    openAccount: (accountId: AccountId) -> Unit,
    openFolder: (accountId: AccountId, folderId: Long) -> Unit,
    openUnifiedFolder: () -> Unit,
    openManageFolders: () -> Unit,
    openSettings: () -> Unit,
    closeDrawer: () -> Unit,
    viewModel: DrawerContract.ViewModel = koinViewModel<DrawerViewModel>(),
) {
    val (state, dispatch) = viewModel.observe { effect ->
        when (effect) {
            is DrawerContract.Effect.OpenAccount -> openAccount(effect.accountId)

            is DrawerContract.Effect.OpenFolder -> openFolder(
                effect.accountId,
                effect.folderId,
            )

            DrawerContract.Effect.OpenUnifiedFolder -> openUnifiedFolder()

            is DrawerContract.Effect.OpenManageFolders -> openManageFolders()

            is DrawerContract.Effect.OpenSettings -> openSettings()

            DrawerContract.Effect.CloseDrawer -> closeDrawer()
        }
    }

    LaunchedEffect(drawerState.selectedAccountId) {
        dispatch(DrawerContract.Event.SelectAccount(drawerState.selectedAccountId))
    }

    LaunchedEffect(drawerState.selectedFolderId) {
        dispatch(DrawerContract.Event.SelectFolder(drawerState.selectedFolderId))
    }

    PullToRefreshBox(
        isRefreshing = state.value.isLoading,
        onRefresh = { dispatch(DrawerContract.Event.OnSyncAccount) },
    ) {
        DrawerContent(
            state = state.value,
            onEvent = { dispatch(it) },
        )
    }
}
