import 'package:flutter/material.dart';

import '../core/api_service.dart';

class ProjectsScreen extends StatefulWidget {
  const ProjectsScreen({super.key, required this.readOnly});
  final bool readOnly;

  @override
  State<ProjectsScreen> createState() => _ProjectsScreenState();
}

class _ProjectsScreenState extends State<ProjectsScreen> {
  late Future<List<dynamic>> projects = ApiService.instance.getProjects();
  final name = TextEditingController();
  final description = TextEditingController();
  bool saving = false;

  @override
  void dispose() {
    name.dispose();
    description.dispose();
    super.dispose();
  }

  Future<void> save() async {
    if (saving) return;
    if (name.text.trim().isEmpty || description.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Isi nama dan deskripsi proyek.')),
      );
      return;
    }
    setState(() => saving = true);
    try {
      await ApiService.instance.createProject(
        name.text.trim(),
        description.text.trim(),
      );
      if (!mounted) return;
      name.clear();
      description.clear();
      setState(() => projects = ApiService.instance.getProjects());
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(error.toString())));
      }
    } finally {
      if (mounted) setState(() => saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Proyek PKL saya')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          if (!widget.readOnly) ...[
            TextField(
              controller: name,
              enabled: !saving,
              maxLength: 255,
              decoration: const InputDecoration(labelText: 'Nama proyek'),
            ),
            TextField(
              controller: description,
              enabled: !saving,
              maxLength: 3000,
              maxLines: 3,
              decoration: const InputDecoration(labelText: 'Deskripsi'),
            ),
            FilledButton(
              onPressed: saving ? null : save,
              child: Text(saving ? 'Menyimpan…' : 'Tambah proyek'),
            ),
          ],
          FutureBuilder<List<dynamic>>(
            future: projects,
            builder: (context, result) {
              if (result.hasError) {
                return ListTile(
                  title: Text(result.error.toString()),
                  trailing: IconButton(
                    tooltip: 'Coba lagi',
                    icon: const Icon(Icons.refresh),
                    onPressed: () => setState(
                      () => projects = ApiService.instance.getProjects(),
                    ),
                  ),
                );
              }
              if (!result.hasData) {
                return const Center(child: CircularProgressIndicator());
              }
              if (result.data!.isEmpty) {
                return const ListTile(title: Text('Belum ada proyek.'));
              }
              return Column(
                children: [
                  for (final project in result.data!.whereType<Map>())
                    ListTile(
                      title: Text('${project['name']}'),
                      subtitle: Text('${project['description'] ?? ''}'),
                      trailing: Text('${project['status']}'),
                    ),
                ],
              );
            },
          ),
        ],
      ),
    );
  }
}
