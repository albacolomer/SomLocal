import 'package:flutter/material.dart';
import 'package:somlocal/utils/colors.dart';
import 'package:somlocal/utils/constants.dart';
import 'package:somlocal/services/admin_service.dart';
import 'package:somlocal/views/admin/widgets/user_card.dart';
import 'package:somlocal/views/admin/widgets/search_bar.dart';
import 'package:somlocal/views/admin/dialogs/delete_confirmation_dialog.dart';
import 'package:somlocal/views/admin/dialogs/block_confirmation_dialog.dart';
import 'package:somlocal/views/admin/dialogs/create_association_dialog.dart';
import 'package:somlocal/views/admin/dialogs/edit_association_dialog.dart';

class AdminAssociationsScreen extends StatefulWidget {
  const AdminAssociationsScreen({super.key});

  @override
  State<AdminAssociationsScreen> createState() => _AdminAssociationsScreenState();
}

class _AdminAssociationsScreenState extends State<AdminAssociationsScreen> {
  final AdminService _adminService = AdminService();
  List<Map<String, dynamic>> _allAssociations = [];
  List<Map<String, dynamic>> _filteredAssociations = [];
  bool _loading = true;
  String _searchQuery = '';

  @override
  void initState() {
    super.initState();
    _loadAssociations();
  }

  Future<void> _loadAssociations() async {
    setState(() => _loading = true);
    try {
      final associations = await _adminService.getAllAssociations();
      if (mounted) {
        setState(() {
          _allAssociations = associations;
          _filteredAssociations = associations;
          _loading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() => _loading = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error carregant associacions: $e'),
            backgroundColor: AppColors.error,
          ),
        );
      }
    }
  }

  void _filterAssociations() {
    setState(() {
      _filteredAssociations = _allAssociations.where((association) {
        final name = association['nom'].toString().toLowerCase();
        final email = association['email'].toString().toLowerCase();
        final query = _searchQuery.toLowerCase();
        return name.contains(query) || email.contains(query);
      }).toList();
    });
  }

  Future<void> _handleDelete(Map<String, dynamic> association) async {
    final userName = association['nom'];
    final confirmed = await DeleteConfirmationDialog.show(context, userName);

    if (confirmed == true && mounted) {
      try {
        await _adminService.deleteAssociation(association['uid']);
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Associació eliminada correctament'),
              backgroundColor: AppColors.primary,
            ),
          );
          _loadAssociations();
        }
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Error eliminant associació: $e'),
              backgroundColor: AppColors.error,
            ),
          );
        }
      }
    }
  }

  Future<void> _handleBlock(Map<String, dynamic> association) async {
    final userName = association['nom'];
    final isBlocked = association['blocked'] == true;
    final confirmed = await BlockConfirmationDialog.show(
      context,
      userName,
      isBlocked,
    );

    if (confirmed == true && mounted) {
      try {
        await _adminService.toggleAssociationBlock(association['uid'], !isBlocked);
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                isBlocked
                    ? 'Associació desbloquejada correctament'
                    : 'Associació bloquejada correctament',
              ),
              backgroundColor: AppColors.primary,
            ),
          );
          _loadAssociations();
        }
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Error: $e'),
              backgroundColor: AppColors.error,
            ),
          );
        }
      }
    }
  }

  Future<void> _handleEdit(Map<String, dynamic> association) async {
    final result = await showDialog<bool>(
      context: context,
      builder: (context) => EditAssociationDialog(associationData: association),
    );

    if (result == true && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Associació actualitzada correctament'),
          backgroundColor: AppColors.primary,
        ),
      );
      _loadAssociations();
    }
  }

  Future<void> _handleCreate() async {
    final result = await showDialog<bool>(
      context: context,
      builder: (context) => const CreateAssociationDialog(),
    );

    if (result == true && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Associació creada correctament'),
          backgroundColor: AppColors.primary,
        ),
      );
      _loadAssociations();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.background,
        elevation: 0,
        title: const Text(
          'GESTIÓ D\'ASSOCIACIONS',
          style: TextStyle(
            color: AppColors.textPrimary,
            fontWeight: FontWeight.bold,
          ),
        ),
        centerTitle: true,
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh, color: AppColors.primary),
            onPressed: _loadAssociations,
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(AppConstants.paddingMedium),
            child: AdminSearchBar(
              hintText: 'Cercar per nom o email...',
              onChanged: (value) {
                setState(() {
                  _searchQuery = value;
                });
                _filterAssociations();
              },
            ),
          ),
          Expanded(
            child: _loading
                ? const Center(
                    child: CircularProgressIndicator(color: AppColors.primary),
                  )
                : _filteredAssociations.isEmpty
                    ? Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              Icons.group_outlined,
                              size: 80,
                              color: AppColors.primary.withValues(alpha: 0.3),
                            ),
                            const SizedBox(height: 16),
                            Text(
                              _searchQuery.isEmpty
                                  ? 'No hi ha associacions'
                                  : 'No s\'han trobat associacions',
                              style: const TextStyle(
                                fontSize: 18,
                                color: AppColors.textPrimary,
                              ),
                            ),
                          ],
                        ),
                      )
                    : ListView.builder(
                        itemCount: _filteredAssociations.length,
                        itemBuilder: (context, index) {
                          final association = _filteredAssociations[index];
                          return UserCard(
                            userData: association,
                            userType: UserType.association,
                            onEdit: () => _handleEdit(association),
                            onBlock: () => _handleBlock(association),
                            onDelete: () => _handleDelete(association),
                          );
                        },
                      ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: _handleCreate,
        backgroundColor: AppColors.primary,
        child: const Icon(Icons.add, color: AppColors.white),
      ),
    );
  }
}
