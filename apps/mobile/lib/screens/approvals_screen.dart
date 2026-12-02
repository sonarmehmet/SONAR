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
    final tk = Tokens.instance;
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

    return ListView(
      padding: const EdgeInsets.all(16),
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
