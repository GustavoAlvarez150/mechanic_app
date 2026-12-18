import 'package:flutter/material.dart';
import '../models/models.dart';
import '../state/workshop_store.dart';
import '../theme/app_theme.dart';
import '../utils/formatters.dart';
import '../widgets/job_form_dialog.dart';

class JobsScreen extends StatefulWidget {
  final WorkshopStore store;

  const JobsScreen({super.key, required this.store});

  @override
  State<JobsScreen> createState() => _JobsScreenState();
}

class _JobsScreenState extends State<JobsScreen> {
  String _search = '';

  Future<void> _openForm([Job? job]) async {
    await showDialog(
      context: context,
      builder: (_) => JobFormDialog(
        store: widget.store,
        existing: job,
      ),
    );
  }

  void _addToActiveQuote(Job job) {
    widget.store.addCatalogJobToQuote(job);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          '"${job.name}" (+${job.defaultProducts.length} refacciones) agregado a la cotización.',
        ),
        duration: const Duration(seconds: 2),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final filtered = widget.store.jobs.where((j) {
      final q = _search.trim().toLowerCase();
      if (q.isEmpty) return true;
      return j.name.toLowerCase().contains(q) ||
          j.category.toLowerCase().contains(q) ||
          j.description.toLowerCase().contains(q);
    }).toList();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Trabajos y Mano de Obra'),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _openForm(),
        icon: const Icon(Icons.add),
        label: const Text('Nuevo trabajo'),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 10),
            child: TextField(
              decoration: const InputDecoration(
                prefixIcon: Icon(Icons.search),
                hintText: 'Buscar trabajo, servicio o categoría...',
              ),
              onChanged: (v) => setState(() => _search = v),
            ),
          ),
          Expanded(
            child: filtered.isEmpty
                ? Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(Icons.build_circle_outlined,
                            size: 56, color: Colors.grey),
                        const SizedBox(height: 8),
                        const Text(
                          'No hay trabajos registrados',
                          style: TextStyle(color: Colors.grey),
                        ),
                        const SizedBox(height: 12),
                        FilledButton.icon(
                          onPressed: () => _openForm(),
                          icon: const Icon(Icons.add),
                          label: const Text('Registrar trabajo'),
                        ),
                      ],
                    ),
                  )
                : ListView.separated(
                    padding: const EdgeInsets.fromLTRB(16, 4, 16, 88),
                    itemCount: filtered.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 10),
                    itemBuilder: (context, index) {
                      final job = filtered[index];
                      return Card(
                        child: Padding(
                          padding: const EdgeInsets.all(14),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Container(
                                    width: 42,
                                    height: 42,
                                    decoration: BoxDecoration(
                                      color: AppTheme.primarySlate
                                          .withValues(alpha: 0.08),
                                      borderRadius: BorderRadius.circular(10),
                                    ),
                                    child: const Icon(
                                      Icons.handyman_outlined,
                                      color: AppTheme.primarySlate,
                                    ),
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          job.name,
                                          style: const TextStyle(
                                            fontWeight: FontWeight.w700,
                                            fontSize: 15,
                                          ),
                                        ),
                                        const SizedBox(height: 3),
                                        Wrap(
                                          spacing: 8,
                                          runSpacing: 4,
                                          children: [
                                            Container(
                                              padding:
                                                  const EdgeInsets.symmetric(
                                                      horizontal: 8,
                                                      vertical: 2),
                                              decoration: BoxDecoration(
                                                color: AppTheme.primarySlate
                                                    .withValues(alpha: 0.1),
                                                borderRadius:
                                                    BorderRadius.circular(20),
                                              ),
                                              child: Text(
                                                job.category,
                                                style: const TextStyle(
                                                  fontSize: 11,
                                                  fontWeight: FontWeight.w600,
                                                  color: AppTheme.primarySlate,
                                                ),
                                              ),
                                            ),
                                            Text(
                                              'Mano de obra: ${AppFormatters.currency(job.unitPrice)} / ${job.unit}',
                                              style: const TextStyle(
                                                fontSize: 12,
                                                color: Color(0xFF475569),
                                                fontWeight: FontWeight.w600,
                                              ),
                                            ),
                                          ],
                                        ),
                                        if (job.description.isNotEmpty) ...[
                                          const SizedBox(height: 4),
                                          Text(
                                            job.description,
                                            style: const TextStyle(
                                              fontSize: 12.5,
                                              color: Color(0xFF64748B),
                                            ),
                                          ),
                                        ],
                                      ],
                                    ),
                                  ),
                                  PopupMenuButton<String>(
                                    onSelected: (action) {
                                      if (action == 'edit') {
                                        _openForm(job);
                                      } else if (action == 'delete') {
                                        widget.store.deleteJob(job.id);
                                      }
                                    },
                                    itemBuilder: (_) => const [
                                      PopupMenuItem(
                                        value: 'edit',
                                        child: Text('Editar / Productos'),
                                      ),
                                      PopupMenuItem(
                                        value: 'delete',
                                        child: Text(
                                          'Eliminar',
                                          style: TextStyle(color: Colors.red),
                                        ),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                              if (job.defaultProducts.isNotEmpty) ...[
                                const Divider(height: 18),
                                const Text(
                                  'Productos incluidos:',
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w700,
                                    color: Color(0xFF475569),
                                  ),
                                ),
                                const SizedBox(height: 6),
                                Wrap(
                                  spacing: 6,
                                  runSpacing: 6,
                                  children: job.defaultProducts
                                      .map(
                                        (p) => Chip(
                                          visualDensity: VisualDensity.compact,
                                          backgroundColor:
                                              const Color(0xFFF8FAFC),
                                          label: Text(
                                            '${AppFormatters.quantity(p.quantity)} ${p.unit} ${p.name} (${AppFormatters.currency(p.total)})',
                                            style:
                                                const TextStyle(fontSize: 11.5),
                                          ),
                                        ),
                                      )
                                      .toList(),
                                ),
                              ],
                              const SizedBox(height: 10),
                              Wrap(
                                alignment: WrapAlignment.spaceBetween,
                                crossAxisAlignment: WrapCrossAlignment.center,
                                spacing: 8,
                                runSpacing: 8,
                                children: [
                                  Text(
                                    'Total estimado: ${AppFormatters.currency(job.estimatedTotal)}',
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w800,
                                      color: AppTheme.primarySlate,
                                    ),
                                  ),
                                  Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      OutlinedButton.icon(
                                        style: OutlinedButton.styleFrom(
                                          padding: const EdgeInsets.symmetric(
                                              horizontal: 12, vertical: 8),
                                        ),
                                        onPressed: () => _openForm(job),
                                        icon: const Icon(Icons.edit_outlined,
                                            size: 16),
                                        label: const Text('Editar'),
                                      ),
                                      const SizedBox(width: 8),
                                      FilledButton.icon(
                                        style: FilledButton.styleFrom(
                                          backgroundColor:
                                              AppTheme.accentOrange,
                                          padding: const EdgeInsets.symmetric(
                                              horizontal: 12, vertical: 8),
                                        ),
                                        onPressed: () => _addToActiveQuote(job),
                                        icon: const Icon(Icons.add, size: 16),
                                        label: const Text('Cotizar'),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}
