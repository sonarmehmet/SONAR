// Onay bekleyenler listesi. Onay kaydı kalıcıdır; karar verilince silinmez, durumu değişir.
import 'package:flutter/material.dart';

import '../core/l10n.dart';
import '../core/models.dart';
import '../core/store.dart';
import '../core/tokens.dart';

class ApprovalsScreen extends StatelessWidget {
  const ApprovalsScreen({super.key, required this.store});

  final Store store;

  @override
  Widget build(BuildContext context) {
    final all = [...store.data.approvals]..sort((a, b) => b.createdAt.compareTo(a.createdAt));
    final pending = all.where((a) => a.status == ApprovalStatus.pending).toList();
    final done = all.where((a) => a.status != ApprovalStatus.pending).toList();
    String who(String id) => store.data.staff.where((s) => s.id == id).firstOrNull?.name ?? id;

    void decide(Approval a, ApprovalStatus s) {
      final err = store.decideApproval(a.id, s);
      if (err != null) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(t(err))));
      }
    }

    void create() {
      final staff = store.data.staff;
      if (staff.isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(t('err.need_staff'))));
        return;
      }
      final summary = TextEditingController();
      var kind = ApprovalKind.other;
      var by = staff.first.id;
      showModalBottomSheet<void>(
        context: context,
        isScrollControlled: true,
        builder: (sheet) => Padding(
          padding: EdgeInsets.fromLTRB(16, 16, 16, 16 + MediaQuery.of(sheet).viewInsets.bottom),
          child: StatefulBuilder(
            builder: (ctx, setState) => SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(t('approval.new'), style: Theme.of(ctx).textTheme.titleMedium),
                  const SizedBox(height: 12),
                  DropdownButtonFormField<ApprovalKind>(
                    initialValue: kind,
                    decoration: InputDecoration(labelText: t('approval.kind')),
                    items: [
                      for (final k in ApprovalKind.values)
                        DropdownMenuItem(value: k, child: Text(t('approval.kind.${k.name}'))),
                    ],
                    onChanged: (v) => setState(() => kind = v ?? kind),
                  ),
                  const SizedBox(height: 10),
                  DropdownButtonFormField<String>(
                    initialValue: by,
                    decoration: InputDecoration(labelText: t('approval.requested_by')),
                    items: [for (final s in staff) DropdownMenuItem(value: s.id, child: Text(s.name))],
                    onChanged: (v) => setState(() => by = v ?? by),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: summary,
                    maxLines: 3,
                    decoration: InputDecoration(labelText: t('approval.summary')),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      TextButton(onPressed: () => Navigator.pop(sheet), child: Text(t('btn.cancel'))),
                      const SizedBox(width: 8),
                      FilledButton(
                        onPressed: () {
                          final err = store.requestApproval(kind: kind, summary: summary.text, requestedBy: by);
                          if (err != null) {
                            ScaffoldMessenger.of(ctx).showSnackBar(SnackBar(content: Text(t(err))));
                          } else {
                            Navigator.pop(sheet);
                          }
                        },
                        child: Text(t('btn.save')),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      );
    }

    return Scaffold(
      backgroundColor: Colors.transparent,
      floatingActionButton: FloatingActionButton.extended(
        onPressed: create,
        icon: const Icon(Icons.add),
        label: Text(t('approval.new')),
      ),
      body: _list(context, pending, done, who, decide),
    );
  }

  Widget _list(
    BuildContext context,
    List<Approval> pending,
    List<Approval> done,
    String Function(String) who,
    void Function(Approval, ApprovalStatus) decide,
  ) {
    final tk = Tokens.instance;
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 88),
      children: [
        Text(t('approval.title'), style: Theme.of(context).textTheme.titleLarge),
        const SizedBox(height: 8),
        if (pending.isEmpty) Text(t('approval.empty'), style: TextStyle(color: tk.color('textMuted'))),
        for (final a in pending)
          Card(
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(t('approval.kind.${a.kind.name}'), style: Theme.of(context).textTheme.titleMedium),
                  if (a.summary != null) Text(a.summary!),
                  Text(
                    '${t('approval.requested_by')}: ${who(a.requestedBy)}',
                    style: TextStyle(color: tk.color('textMuted')),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      TextButton(
                        onPressed: () => decide(a, ApprovalStatus.rejected),
                        child: Text(t('approval.reject'), style: TextStyle(color: tk.color('danger'))),
                      ),
                      const SizedBox(width: 8),
                      FilledButton(
                        onPressed: () => decide(a, ApprovalStatus.approved),
                        child: Text(t('approval.approve')),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        if (done.isNotEmpty) ...[
          const SizedBox(height: 16),
          Text(t('approval.decided'), style: Theme.of(context).textTheme.titleMedium),
          for (final a in done)
            ListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(t('approval.kind.${a.kind.name}')),
              subtitle: Text(a.summary ?? who(a.requestedBy)),
              trailing: Text(t('approval.status.${a.status.name}')),
            ),
        ],
      ],
    );
  }
}
