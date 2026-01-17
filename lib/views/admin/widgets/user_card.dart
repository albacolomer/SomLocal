import 'package:flutter/material.dart';
import 'package:somlocal/utils/colors.dart';
import 'package:somlocal/utils/constants.dart';

enum UserType { client, comercio, association }

class UserCard extends StatelessWidget {
  final Map<String, dynamic> userData;
  final UserType userType;
  final VoidCallback onEdit;
  final VoidCallback onBlock;
  final VoidCallback onDelete;

  const UserCard({
    super.key,
    required this.userData,
    required this.userType,
    required this.onEdit,
    required this.onBlock,
    required this.onDelete,
  });

  String _getUserName() {
    switch (userType) {
      case UserType.client:
        return '${userData['nom']} ${userData['cognoms']}';
      case UserType.comercio:
      case UserType.association:
        return userData['nom'] ?? 'Sense nom';
    }
  }

  String _getSubtitle() {
    switch (userType) {
      case UserType.client:
        return userData['email'] ?? '';
      case UserType.comercio:
        return userData['categoria'] ?? '';
      case UserType.association:
        return userData['municipi'] ?? '';
    }
  }

  String? _getImageUrl() {
    switch (userType) {
      case UserType.client:
        return userData['foto_perfil_url'];
      case UserType.comercio:
      case UserType.association:
        return userData['logo_url'];
    }
  }

  bool _isBlocked() {
    return userData['blocked'] == true;
  }

  @override
  Widget build(BuildContext context) {
    final imageUrl = _getImageUrl();
    final isBlocked = _isBlocked();

    return Card(
      margin: const EdgeInsets.symmetric(
        horizontal: AppConstants.paddingMedium,
        vertical: AppConstants.paddingSmall,
      ),
      elevation: 2,
      color: AppColors.background,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppConstants.borderRadiusMedium),
      ),
      child: InkWell(
        onTap: onEdit,
        borderRadius: BorderRadius.circular(AppConstants.borderRadiusMedium),
        child: Padding(
          padding: const EdgeInsets.all(AppConstants.paddingMedium),
          child: Row(
            children: [
              // Avatar/Logo
              Container(
                width: 60,
                height: 60,
                decoration: BoxDecoration(
                  color: AppColors.primary.withValues(alpha: 0.1),
                  borderRadius:
                      BorderRadius.circular(userType == UserType.client ? 30 : AppConstants.borderRadiusSmall),
                  image: imageUrl != null && imageUrl.isNotEmpty
                      ? DecorationImage(
                          image: NetworkImage(imageUrl),
                          fit: BoxFit.cover,
                        )
                      : null,
                ),
                child: imageUrl == null || imageUrl.isEmpty
                    ? Icon(
                        userType == UserType.client
                            ? Icons.person
                            : (userType == UserType.comercio ? Icons.store : Icons.group),
                        size: 30,
                        color: AppColors.primary.withValues(alpha: 0.5),
                      )
                    : null,
              ),

              const SizedBox(width: AppConstants.paddingMedium),

              // User info
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      _getUserName(),
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: AppColors.textPrimary,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 4),
                    Text(
                      userData['email'] ?? '',
                      style: TextStyle(
                        fontSize: 13,
                        color: AppColors.textPrimary.withValues(alpha: 0.6),
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    if (_getSubtitle().isNotEmpty && userType != UserType.client) ...[
                      const SizedBox(height: 2),
                      Text(
                        _getSubtitle(),
                        style: TextStyle(
                          fontSize: 12,
                          color: AppColors.textPrimary.withValues(alpha: 0.5),
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                    const SizedBox(height: 4),
                    // Status badge
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: isBlocked
                            ? AppColors.error.withValues(alpha: 0.1)
                            : Colors.green.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(
                        isBlocked ? 'Bloquejat' : 'Actiu',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: isBlocked ? AppColors.error : Colors.green,
                        ),
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(width: 8),

              // Actions menu
              PopupMenuButton<String>(
                color: AppColors.background,
                onSelected: (value) {
                  if (value == 'edit') {
                    onEdit();
                  } else if (value == 'block') {
                    onBlock();
                  } else if (value == 'delete') {
                    onDelete();
                  }
                },
                itemBuilder: (context) => [
                  const PopupMenuItem(
                    value: 'edit',
                    child: Row(
                      children: [
                        Icon(Icons.edit, size: 20, color: AppColors.primary),
                        SizedBox(width: 12),
                        Text('Editar'),
                      ],
                    ),
                  ),
                  PopupMenuItem(
                    value: 'block',
                    child: Row(
                      children: [
                        Icon(
                          isBlocked ? Icons.play_arrow : Icons.block,
                          size: 20,
                          color: isBlocked ? Colors.green : Colors.orange,
                        ),
                        const SizedBox(width: 12),
                        Text(isBlocked ? 'Desbloquejar' : 'Bloquejar'),
                      ],
                    ),
                  ),
                  const PopupMenuItem(
                    value: 'delete',
                    child: Row(
                      children: [
                        Icon(Icons.delete, size: 20, color: AppColors.error),
                        SizedBox(width: 12),
                        Text('Eliminar'),
                      ],
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
