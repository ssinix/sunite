import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:sunite/models/group.dart';
import 'package:sunite/models/join_request.dart';
import 'package:sunite/providers/group_provider.dart';
import 'package:sunite/utils/app_colors.dart';
import 'package:sunite/utils/app_spacing.dart';
import 'package:sunite/widgets/group_card.dart';
import 'package:sunite/widgets/status_label.dart';

// One request on My Groups > My Requests: the requested group with the
// request's status, and a button to cancel or remove the request. The
// user isn't a member of the group, so the card listens to the group
// itself to show its latest details.
class SentRequestCard extends StatefulWidget {
  final JoinRequest request;
  final ValueChanged<Group> onTap; // opens Group Detail
  final VoidCallback onRemove;

  const SentRequestCard({
    super.key,
    required this.request,
    required this.onTap,
    required this.onRemove,
  });

  @override
  State<SentRequestCard> createState() => _SentRequestCardState();
}

class _SentRequestCardState extends State<SentRequestCard> {
  // Created once, so a rebuild doesn't start a new Firestore listener
  late final Stream<Group?> _groupStream;

  @override
  void initState() {
    super.initState();
    _groupStream = context.read<GroupProvider>().watchGroup(
      widget.request.groupId,
    );
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<Group?>(
      stream: _groupStream,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return _buildMessageCard('Could not load this group');
        }
        if (snapshot.connectionState == ConnectionState.waiting) {
          return _buildMessageCard('Loading group…');
        }
        final group = snapshot.data;
        if (group == null) {
          // The request can still be removed after its group is deleted
          return _buildMessageCard('This group no longer exists');
        }

        return GroupCard(
          group: group,
          badge: _buildStatusLabel(),
          onTap: () => widget.onTap(group),
          action: _buildRemoveButton(),
        );
      },
    );
  }

  Widget _buildMessageCard(String message) {
    return Card(
      margin: const EdgeInsets.only(bottom: AppSpacing.sm),
      child: ListTile(title: Text(message), trailing: _buildRemoveButton()),
    );
  }

  Widget _buildRemoveButton() {
    return TextButton(
      onPressed: widget.onRemove,
      child: Text(
        widget.request.status == RequestStatus.pending
            ? 'Cancel request'
            : 'Remove',
      ),
    );
  }

  Widget _buildStatusLabel() {
    final colors = Theme.of(context).colorScheme;

    if (widget.request.status == RequestStatus.pending) {
      return const StatusLabel(
        text: 'Pending',
        color: AppColors.warning,
        textColor: Colors.black87,
      );
    }
    return StatusLabel(
      text: 'Declined',
      color: colors.error,
      textColor: colors.onError,
    );
  }
}
