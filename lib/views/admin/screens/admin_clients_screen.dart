import 'package:flutter/material.dart';
import 'package:somlocal/utils/colors.dart';
import 'package:somlocal/utils/constants.dart';
import 'package:somlocal/services/admin_service.dart';
import 'package:somlocal/views/admin/widgets/user_card.dart';
import 'package:somlocal/views/admin/widgets/search_bar.dart';
import 'package:somlocal/views/admin/dialogs/delete_confirmation_dialog.dart';
import 'package:somlocal/views/admin/dialogs/block_confirmation_dialog.dart';
import 'package:somlocal/views/admin/dialogs/create_client_dialog.dart';
import 'package:somlocal/views/admin/dialogs/edit_client_dialog.dart';

class AdminClientsScreen extends StatefulWidget {
  const AdminClientsScreen({super.key});

  @override
  State<AdminClientsScreen> createState() => _AdminClientsScreenState();
}

class _AdminClientsScreenState extends State<AdminClientsScreen> {
  final AdminService _adminService = AdminService();
  List<Map<String, dynamic>> _allClients = [];
  List<Map<String, dynamic>> _filteredClients = [];
  bool _loading = true;
  String _searchQuery = '';

  @override
  void initState() {
    super.initState();
    _loadClients();
  }

  Future<void> _loadClients() async {
    setState(() => _loading = true);
    try {
      final clients = await _adminService.getAllClients();
      if (mounted) {
        setState(() {
          _allClients = clients;
          _filteredClients = clients;
          _loading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() => _loading = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error carregant clients: $e'),
            backgroundColor: AppColors.error,
          ),
        );
      }
    }
  }

  void _filterClients() {
    setState(() {
      _filteredClients = _allClients.where((client) {
        final name = '${client['nom']} ${client['cognoms']}'.toLowerCase();
        final email = client['email'].toString().toLowerCase();
        final query = _searchQuery.toLowerCase();
        return name.contains(query) || email.contains(query);
      }).toList();
    });
  }

  Future<void> _handleDelete(Map<String, dynamic> client) async {
    final userName = '${client['nom']} ${client['cognoms']}';
    final confirmed = await DeleteConfirmationDialog.show(context, userName);

    if (confirmed == true && mounted) {
      try {
        await _adminService.deleteClient(client['uid']);
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Client eliminat correctament'),
              backgroundColor: AppColors.primary,
            ),
          );
          _loadClients();
        }
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Error eliminant client: $e'),
              backgroundColor: AppColors.error,
            ),
          );
        }
      }
    }
  }

  Future<void> _handleBlock(Map<String, dynamic> client) async {
    final userName = '${client['nom']} ${client['cognoms']}';
    final isBlocked = client['blocked'] == true;
    final confirmed = await BlockConfirmationDialog.show(
      context,
      userName,
      isBlocked,
    );

    if (confirmed == true && mounted) {
      try {
        await _adminService.toggleClientBlock(client['uid'], !isBlocked);
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                isBlocked
                    ? 'Client desbloquejat correctament'
                    : 'Client bloquejat correctament',
              ),
              backgroundColor: AppColors.primary,
            ),
          );
          _loadClients();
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

  Future<void> _handleEdit(Map<String, dynamic> client) async {
    final result = await showDialog<bool>(
      context: context,
      builder: (context) => EditClientDialog(clientData: client),
    );

    if (result == true && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Client actualitzat correctament'),
          backgroundColor: AppColors.primary,
        ),
      );
      _loadClients();
    }
  }

  Future<void> _handleCreate() async {
    final result = await showDialog<bool>(
      context: context,
      builder: (context) => const CreateClientDialog(),
    );

    if (result == true && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Client creat correctament'),
          backgroundColor: AppColors.primary,
        ),
      );
      _loadClients();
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
          'GESTIÓ DE CLIENTS',
          style: TextStyle(
            color: AppColors.textPrimary,
            fontWeight: FontWeight.bold,
          ),
        ),
        centerTitle: true,
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh, color: AppColors.primary),
            onPressed: _loadClients,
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
                _filterClients();
              },
            ),
          ),
          Expanded(
            child: _loading
                ? const Center(
                    child: CircularProgressIndicator(color: AppColors.primary),
                  )
                : _filteredClients.isEmpty
                    ? Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              Icons.people_outline,
                              size: 80,
                              color: AppColors.primary.withValues(alpha: 0.3),
                            ),
                            const SizedBox(height: 16),
                            Text(
                              _searchQuery.isEmpty
                                  ? 'No hi ha clients'
                                  : 'No s\'han trobat clients',
                              style: const TextStyle(
                                fontSize: 18,
                                color: AppColors.textPrimary,
                              ),
                            ),
                          ],
                        ),
                      )
                    : ListView.builder(
                        itemCount: _filteredClients.length,
                        itemBuilder: (context, index) {
                          final client = _filteredClients[index];
                          return UserCard(
                            userData: client,
                            userType: UserType.client,
                            onEdit: () => _handleEdit(client),
                            onBlock: () => _handleBlock(client),
                            onDelete: () => _handleDelete(client),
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
