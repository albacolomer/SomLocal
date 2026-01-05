import 'package:flutter/material.dart';
import 'package:somlocal/utils/colors.dart';
import 'package:somlocal/utils/constants.dart';
import 'package:somlocal/services/admin_service.dart';
import 'package:somlocal/views/admin/widgets/user_card.dart';
import 'package:somlocal/views/admin/widgets/search_bar.dart';
import 'package:somlocal/views/admin/dialogs/delete_confirmation_dialog.dart';
import 'package:somlocal/views/admin/dialogs/block_confirmation_dialog.dart';
import 'package:somlocal/views/admin/dialogs/create_comercio_dialog.dart';
import 'package:somlocal/views/admin/dialogs/edit_comercio_dialog.dart';

class AdminComerciosScreen extends StatefulWidget {
  const AdminComerciosScreen({super.key});

  @override
  State<AdminComerciosScreen> createState() => _AdminComerciosScreenState();
}

class _AdminComerciosScreenState extends State<AdminComerciosScreen> {
  final AdminService _adminService = AdminService();
  List<Map<String, dynamic>> _allComercios = [];
  List<Map<String, dynamic>> _filteredComercios = [];
  bool _loading = true;
  String _searchQuery = '';

  @override
  void initState() {
    super.initState();
    _loadComercios();
  }

  Future<void> _loadComercios() async {
    setState(() => _loading = true);
    try {
      final comercios = await _adminService.getAllComercios();
      if (mounted) {
        setState(() {
          _allComercios = comercios;
          _filteredComercios = comercios;
          _loading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() => _loading = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error carregant comerços: $e'),
            backgroundColor: AppColors.error,
          ),
        );
      }
    }
  }

  void _filterComercios() {
    setState(() {
      _filteredComercios = _allComercios.where((comercio) {
        final name = comercio['nom'].toString().toLowerCase();
        final email = comercio['email'].toString().toLowerCase();
        final query = _searchQuery.toLowerCase();
        return name.contains(query) || email.contains(query);
      }).toList();
    });
  }

  Future<void> _handleDelete(Map<String, dynamic> comercio) async {
    final userName = comercio['nom'];
    final confirmed = await DeleteConfirmationDialog.show(context, userName);

    if (confirmed == true && mounted) {
      try {
        await _adminService.deleteComercio(comercio['uid']);
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Comerç eliminat correctament'),
              backgroundColor: AppColors.primary,
            ),
          );
          _loadComercios();
        }
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Error eliminant comerç: $e'),
              backgroundColor: AppColors.error,
            ),
          );
        }
      }
    }
  }

  Future<void> _handleBlock(Map<String, dynamic> comercio) async {
    final userName = comercio['nom'];
    final isBlocked = comercio['blocked'] == true;
    final confirmed = await BlockConfirmationDialog.show(
      context,
      userName,
      isBlocked,
    );

    if (confirmed == true && mounted) {
      try {
        await _adminService.toggleComercioBlock(comercio['uid'], !isBlocked);
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                isBlocked
                    ? 'Comerç desbloquejat correctament'
                    : 'Comerç bloquejat correctament',
              ),
              backgroundColor: AppColors.primary,
            ),
          );
          _loadComercios();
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

  Future<void> _handleEdit(Map<String, dynamic> comercio) async {
    final result = await showDialog<bool>(
      context: context,
      builder: (context) => EditComercioDialog(comercioData: comercio),
    );

    if (result == true && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Comerç actualitzat correctament'),
          backgroundColor: AppColors.primary,
        ),
      );
      _loadComercios();
    }
  }

  Future<void> _handleCreate() async {
    final result = await showDialog<bool>(
      context: context,
      builder: (context) => const CreateComercioDialog(),
    );

    if (result == true && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Comerç creat correctament'),
          backgroundColor: AppColors.primary,
        ),
      );
      _loadComercios();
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
          'GESTIÓ DE COMERÇOS',
          style: TextStyle(
            color: AppColors.textPrimary,
            fontWeight: FontWeight.bold,
          ),
        ),
        centerTitle: true,
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh, color: AppColors.primary),
            onPressed: _loadComercios,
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
                _filterComercios();
              },
            ),
          ),
          Expanded(
            child: _loading
                ? const Center(
                    child: CircularProgressIndicator(color: AppColors.primary),
                  )
                : _filteredComercios.isEmpty
                    ? Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              Icons.store_outlined,
                              size: 80,
                              color: AppColors.primary.withValues(alpha: 0.3),
                            ),
                            const SizedBox(height: 16),
                            Text(
                              _searchQuery.isEmpty
                                  ? 'No hi ha comerços'
                                  : 'No s\'han trobat comerços',
                              style: const TextStyle(
                                fontSize: 18,
                                color: AppColors.textPrimary,
                              ),
                            ),
                          ],
                        ),
                      )
                    : ListView.builder(
                        itemCount: _filteredComercios.length,
                        itemBuilder: (context, index) {
                          final comercio = _filteredComercios[index];
                          return UserCard(
                            userData: comercio,
                            userType: UserType.comercio,
                            onEdit: () => _handleEdit(comercio),
                            onBlock: () => _handleBlock(comercio),
                            onDelete: () => _handleDelete(comercio),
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
