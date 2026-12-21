package net.thunderbird.feature.navigation.drawer.siderail.domain.usecase

import app.k9mail.legacy.ui.folder.DisplayFolder
import app.k9mail.legacy.ui.folder.DisplayFolderRepository
import kotlinx.coroutines.flow.Flow
import net.thunderbird.feature.account.AccountId

internal class FakeDisplayFolderRepository(
    private val foldersFlow: Flow<List<DisplayFolder>>,
) : DisplayFolderRepository {
    override fun getDisplayFoldersFlow(
        accountId: AccountId,
        includeHiddenFolders: Boolean,
    ): Flow<List<DisplayFolder>> {
        return foldersFlow
    }

    override fun getDisplayFoldersFlow(accountId: AccountId): Flow<List<DisplayFolder>> {
        return foldersFlow
    }
}
