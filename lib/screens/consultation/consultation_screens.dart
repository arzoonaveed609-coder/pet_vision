import 'dart:typed_data';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:pet_vision/cloudinary_service.dart';
import 'package:pet_vision/providers/navigation_provider.dart';
import 'package:pet_vision/screens/shared/pv_widgets.dart';
import 'package:pet_vision/theme/petvision_theme.dart';

DocumentReference<Map<String, dynamic>> _apptRef(String id) =>
    FirebaseFirestore.instance.collection('appointments').doc(id);

void openConsultationChat(BuildContext context, String appointmentId) =>
    Navigator.push(context, MaterialPageRoute(builder: (_) => ConsultationChatScreen(appointmentId: appointmentId)));

/// Opens a Jitsi room that is unique to the appointment (video or audio-only call).
Future<void> startCall(BuildContext context, String appointmentId, {required bool video}) async {
  final room = 'PetVision-$appointmentId';
  final url = 'https://meet.jit.si/$room#config.startWithVideoMuted=${!video}&config.prejoinPageEnabled=false';
  try {
    final ok = await launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication);
    if (!ok && context.mounted) pvSnack(context, 'Could not open the call. Please try again.');
  } catch (e) {
    if (context.mounted) pvSnack(context, 'Could not start the call: $e');
  }
}

bool _chatOpen(String status) => status == 'accepted' || status == 'completed';

/// Screen 2 of the consultation design: "Consultation Chat".
class ConsultationChatScreen extends StatefulWidget {
  final String appointmentId;
  const ConsultationChatScreen({super.key, required this.appointmentId});
  @override
  State<ConsultationChatScreen> createState() => _ConsultationChatScreenState();
}

class _ConsultationChatScreenState extends State<ConsultationChatScreen> {
  final _text = TextEditingController();
  final _scroll = ScrollController();
  final _me = FirebaseAuth.instance.currentUser;
  bool _sending = false, _marking = false;
  int _lastCount = 0;

  CollectionReference<Map<String, dynamic>> get _messages => _apptRef(widget.appointmentId).collection('messages');

  @override
  void dispose() {
    _text.dispose();
    _scroll.dispose();
    super.dispose();
  }

  Future<void> _send({String? imageUrl}) async {
    final t = _text.text.trim();
    if (_me == null || (t.isEmpty && imageUrl == null)) return;
    setState(() => _sending = true);
    try {
      await _messages.add({
        'senderId': _me!.uid,
        'text': t,
        'imageUrl': imageUrl ?? '',
        'read': false,
        'createdAt': FieldValue.serverTimestamp(),
      });
      _text.clear();
    } catch (e) {
      pvSnack(context, 'Message not sent: $e');
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  Future<void> _attach() async {
    final source = await showModalBottomSheet<ImageSource>(
      context: context,
      showDragHandle: true,
      builder: (ctx) => SafeArea(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          ListTile(leading: const Icon(Icons.photo_camera, color: pvPurple), title: const Text('Take a photo'), onTap: () => Navigator.pop(ctx, ImageSource.camera)),
          ListTile(leading: const Icon(Icons.photo_library, color: pvPurple), title: const Text('Choose from gallery'), onTap: () => Navigator.pop(ctx, ImageSource.gallery)),
        ]),
      ),
    );
    if (source == null) return;
    setState(() => _sending = true);
    try {
      final file = await ImagePicker().pickImage(source: source, imageQuality: 75, maxWidth: 1600);
      if (file == null) return;
      final Uint8List bytes = await file.readAsBytes();
      final url = await CloudinaryService.uploadImage(bytes, 'chat_${DateTime.now().millisecondsSinceEpoch}.jpg');
      await _send(imageUrl: url);
    } catch (e) {
      pvSnack(context, 'Could not send the photo: $e');
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  void _markRead(List<QueryDocumentSnapshot<Map<String, dynamic>>> docs) {
    if (_marking || _me == null) return;
    final unread = docs.where((d) => d.data()['senderId'] != _me!.uid && d.data()['read'] != true).toList();
    if (unread.isEmpty) return;
    _marking = true;
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      try {
        final batch = FirebaseFirestore.instance.batch();
        for (final d in unread) {
          batch.update(d.reference, {'read': true});
        }
        await batch.commit();
      } catch (_) {}
      _marking = false;
    });
  }

  void _scrollDown(int count) {
    if (count == _lastCount) return;
    _lastCount = count;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scroll.hasClients) _scroll.jumpTo(_scroll.position.maxScrollExtent);
    });
  }

  @override
  Widget build(BuildContext context) => StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
    stream: _apptRef(widget.appointmentId).snapshots(),
    builder: (context, snap) {
      final a = snap.data?.data();
      final status = '${a?['status'] ?? 'pending'}';
      final isVet = a != null && a['veterinarianId'] == _me?.uid;
      final open = _chatOpen(status);
      return Scaffold(
        backgroundColor: const Color(0xFFF7F5FD),
        appBar: AppBar(
          backgroundColor: const Color(0xFFF7F5FD),
          title: const Text('Consultation Chat', style: TextStyle(fontWeight: FontWeight.w700)),
          actions: [
            IconButton(
                tooltip: 'Voice call',
                icon: const Icon(Icons.call, color: pvPurple),
                onPressed: open ? () => startCall(context, widget.appointmentId, video: false) : null),
            IconButton(
                tooltip: 'Video call',
                icon: const Icon(Icons.videocam, color: pvPurple),
                onPressed: open ? () => startCall(context, widget.appointmentId, video: true) : null),
          ],
        ),
        body: snap.hasError
            ? Center(child: Text('Could not load consultation: ${snap.error}'))
            : a == null
            ? const Center(child: CircularProgressIndicator(color: pvPurple))
            : Column(children: [
          _ChatHeader(appointmentId: widget.appointmentId, a: a, isVet: isVet),
          _PetSummaryCard(petId: '${a['petId'] ?? ''}', petName: '${a['petName'] ?? 'Pet'}', petType: '${a['petType'] ?? 'Pet'}'),
          Expanded(child: open ? _buildMessages() : _closedNotice(status)),
          if (open) _inputBar(),
        ]),
      );
    },
  );

  Widget _closedNotice(String status) => Center(
    child: Padding(
      padding: const EdgeInsets.all(28),
      child: Text(
        status == 'rejected'
            ? 'This appointment was rejected, so chat is not available.'
            : 'Chat opens once the veterinarian accepts the appointment.',
        textAlign: TextAlign.center,
      ),
    ),
  );

  Widget _buildMessages() => StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
    stream: _messages.orderBy('createdAt').snapshots(),
    builder: (context, snap) {
      if (snap.hasError) return Center(child: Text('Could not load messages: ${snap.error}'));
      if (!snap.hasData) return const Center(child: CircularProgressIndicator(color: pvPurple));
      final docs = snap.data!.docs;
      _markRead(docs);
      _scrollDown(docs.length);
      if (docs.isEmpty) return const Center(child: Text('No messages yet. Say hello!'));
      return ListView.builder(
        controller: _scroll,
        padding: const EdgeInsets.fromLTRB(14, 8, 14, 8),
        itemCount: docs.length,
        itemBuilder: (_, i) {
          final m = docs[i].data();
          return _Bubble(
            mine: m['senderId'] == _me?.uid,
            text: '${m['text'] ?? ''}',
            imageUrl: '${m['imageUrl'] ?? ''}',
            time: tsToDate(m['createdAt']) ?? DateTime.now(),
            read: m['read'] == true,
          );
        },
      );
    },
  );

  Widget _inputBar() => SafeArea(
    top: false,
    child: Padding(
      padding: const EdgeInsets.fromLTRB(12, 6, 12, 10),
      child: Row(children: [
        Expanded(
          child: TextField(
            controller: _text,
            minLines: 1,
            maxLines: 4,
            textInputAction: TextInputAction.send,
            onSubmitted: (_) => _send(),
            decoration: InputDecoration(
              hintText: 'Type a message...',
              prefixIcon: IconButton(icon: const Icon(Icons.attach_file), onPressed: _sending ? null : _attach),
              contentPadding: const EdgeInsets.symmetric(vertical: 10),
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(30)),
              enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(30), borderSide: const BorderSide(color: Color(0xFFE8E3F2))),
            ),
          ),
        ),
        const SizedBox(width: 8),
        CircleAvatar(
          radius: 24,
          backgroundColor: pvPurple,
          child: _sending
              ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
              : IconButton(icon: const Icon(Icons.send, color: Colors.white), onPressed: _send),
        ),
      ]),
    ),
  );
}

class _ChatHeader extends StatelessWidget {
  final String appointmentId;
  final Map<String, dynamic> a;
  final bool isVet;
  const _ChatHeader({required this.appointmentId, required this.a, required this.isVet});
  @override
  Widget build(BuildContext context) {
    final vetId = '${a['veterinarianId'] ?? ''}';
    return InkWell(
      onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => ConsultationDetailsScreen(appointmentId: appointmentId))),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 10),
        child: Row(children: [
          if (isVet)
            const CircleAvatar(radius: 38, backgroundColor: pvLavender, child: Icon(Icons.person, color: pvPurple, size: 40))
          else
            VetAvatar(url: '${a['vetPhotoUrl'] ?? ''}', radius: 38),
          const SizedBox(width: 16),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(isVet ? '${a['ownerName'] ?? 'Pet owner'}' : '${a['veterinarianName'] ?? 'Veterinarian'}',
                  style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800, color: pvInk)),
              Text(isVet ? 'Pet owner' : '${a['clinicName'] ?? 'Veterinary Clinic'}', style: const TextStyle(color: Colors.black54)),
              if (!isVet && vetId.isNotEmpty)
                StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
                  stream: FirebaseFirestore.instance.collection('users').doc(vetId).snapshots(),
                  builder: (context, s) {
                    final online = s.data?.data()?['isOnline'] == true;
                    return Row(children: [
                      Icon(Icons.circle, size: 11, color: online ? pvGreen : Colors.grey),
                      const SizedBox(width: 6),
                      Text(online ? 'Online' : 'Offline', style: TextStyle(color: online ? pvGreen : Colors.grey, fontWeight: FontWeight.w600)),
                    ]);
                  },
                ),
            ]),
          ),
        ]),
      ),
    );
  }
}

class _PetSummaryCard extends StatefulWidget {
  final String petId, petName, petType;
  const _PetSummaryCard({required this.petId, required this.petName, required this.petType});
  @override
  State<_PetSummaryCard> createState() => _PetSummaryCardState();
}

class _PetSummaryCardState extends State<_PetSummaryCard> {
  late final Future<String> _summary = _load();

  Future<String> _load() async {
    try {
      final s = await FirebaseFirestore.instance.collection('medicalRecords').where('petId', isEqualTo: widget.petId).get();
      if (s.docs.isEmpty) return 'No records yet';
      final docs = s.docs.toList()
        ..sort((a, b) => (tsToDate(b.data()['createdAt']) ?? DateTime(2000)).compareTo(tsToDate(a.data()['createdAt']) ?? DateTime(2000)));
      final d = docs.first.data();
      return '${d['diagnosis'] ?? d['recordType'] ?? 'Record on file'}';
    } catch (_) {
      return 'Unavailable';
    }
  }

  @override
  Widget build(BuildContext context) => Container(
    margin: const EdgeInsets.symmetric(horizontal: 16),
    padding: const EdgeInsets.all(12),
    decoration: BoxDecoration(color: pvLavender, borderRadius: BorderRadius.circular(16)),
    child: Row(children: [
      const CircleAvatar(backgroundColor: Colors.white, child: Icon(Icons.pets, color: pvPurple)),
      const SizedBox(width: 12),
      Expanded(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text.rich(TextSpan(children: [
            const TextSpan(text: 'Pet: ', style: TextStyle(fontWeight: FontWeight.w800)),
            TextSpan(text: '${widget.petName} (${widget.petType})', style: const TextStyle(fontWeight: FontWeight.w600)),
          ])),
          FutureBuilder<String>(
            future: _summary,
            builder: (_, s) => Text.rich(TextSpan(children: [
              const TextSpan(text: 'Medical Summary: ', style: TextStyle(fontWeight: FontWeight.w800)),
              TextSpan(text: s.data ?? '...'),
            ])),
          ),
        ]),
      ),
    ]),
  );
}

class _Bubble extends StatelessWidget {
  final bool mine, read;
  final String text, imageUrl;
  final DateTime time;
  const _Bubble({required this.mine, required this.text, required this.imageUrl, required this.time, required this.read});
  @override
  Widget build(BuildContext context) => Align(
    alignment: mine ? Alignment.centerRight : Alignment.centerLeft,
    child: Container(
      margin: const EdgeInsets.symmetric(vertical: 5),
      padding: const EdgeInsets.fromLTRB(14, 10, 12, 8),
      constraints: BoxConstraints(maxWidth: MediaQuery.of(context).size.width * .72),
      decoration: BoxDecoration(
        color: mine ? const Color(0xFF8B6FE0) : const Color(0xFFEDEAF6),
        borderRadius: BorderRadius.only(
          topLeft: const Radius.circular(18),
          topRight: const Radius.circular(18),
          bottomLeft: Radius.circular(mine ? 18 : 4),
          bottomRight: Radius.circular(mine ? 4 : 18),
        ),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
        if (imageUrl.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(bottom: 6),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: Image.network(imageUrl, width: 220, fit: BoxFit.cover,
                  errorBuilder: (_, __, ___) => const Padding(padding: EdgeInsets.all(12), child: Icon(Icons.broken_image))),
            ),
          ),
        if (text.isNotEmpty)
          Align(alignment: Alignment.centerLeft, child: Text(text, style: TextStyle(fontSize: 16, color: mine ? Colors.white : pvInk))),
        const SizedBox(height: 3),
        Row(mainAxisSize: MainAxisSize.min, children: [
          Text(fmtClock(time), style: TextStyle(fontSize: 11, color: mine ? Colors.white70 : Colors.black45)),
          if (mine) ...[
            const SizedBox(width: 4),
            Icon(read ? Icons.done_all : Icons.done, size: 15, color: Colors.white70),
          ],
        ]),
      ]),
    ),
  );
}

/// Screen 3 of the consultation design: "Consultation Details".
class ConsultationDetailsScreen extends StatelessWidget {
  final String appointmentId;
  const ConsultationDetailsScreen({super.key, required this.appointmentId});

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: const Color(0xFFF7F5FD),
    appBar: AppBar(
      backgroundColor: const Color(0xFFF7F5FD),
      title: const Text('Consultation Details', style: TextStyle(fontWeight: FontWeight.w700)),
    ),
    body: StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
      stream: _apptRef(appointmentId).snapshots(),
      builder: (context, snap) {
        if (snap.hasError) return Center(child: Text('Could not load consultation: ${snap.error}'));
        if (!snap.hasData) return const Center(child: CircularProgressIndicator(color: pvPurple));
        final a = snap.data!.data();
        if (a == null) return const Center(child: Text('Consultation not found.'));
        final status = '${a['status'] ?? 'pending'}';
        final date = tsToDate(a['appointmentDate']);
        final completed = status == 'completed';
        final isVet = a['veterinarianId'] == FirebaseAuth.instance.currentUser?.uid;
        final summary = '${a['summary'] ?? ''}'.trim();
        final vetId = '${a['veterinarianId'] ?? ''}';
        return ListView(padding: const EdgeInsets.fromLTRB(18, 4, 18, 24), children: [
          Row(children: [
            isVet
                ? const CircleAvatar(radius: 44, backgroundColor: pvLavender, child: Icon(Icons.person, color: pvPurple, size: 44))
                : VetAvatar(url: '${a['vetPhotoUrl'] ?? ''}', radius: 44),
            const SizedBox(width: 16),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(isVet ? '${a['ownerName'] ?? 'Pet owner'}' : '${a['veterinarianName'] ?? 'Veterinarian'}',
                    style: const TextStyle(fontSize: 21, fontWeight: FontWeight.w800, color: pvInk)),
                Text(isVet ? 'Pet: ${a['petName'] ?? ''}' : '${a['clinicName'] ?? 'Veterinary Clinic'}', style: const TextStyle(color: Colors.black54)),
                if (!isVet && vetId.isNotEmpty)
                  FutureBuilder<DocumentSnapshot<Map<String, dynamic>>>(
                    future: FirebaseFirestore.instance.collection('users').doc(vetId).get(),
                    builder: (_, s) {
                      final r = (s.data?.data()?['rating'] as num?)?.toDouble();
                      final n = (s.data?.data()?['reviewCount'] as num?)?.toInt() ?? 0;
                      return Row(children: [
                        const Icon(Icons.star, color: Color(0xFFF5B301), size: 18),
                        const SizedBox(width: 4),
                        Text(r == null ? 'New' : '${r.toStringAsFixed(1)} ($n reviews)', style: const TextStyle(fontWeight: FontWeight.w700)),
                      ]);
                    },
                  ),
              ]),
            ),
          ]),
          const SizedBox(height: 22),
          const Text('Appointment Info', style: TextStyle(fontSize: 19, fontWeight: FontWeight.w800)),
          const SizedBox(height: 10),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(18), border: Border.all(color: const Color(0xFFE8E3F2))),
            child: Column(children: [
              Row(children: [
                const Icon(Icons.calendar_today_outlined, color: pvPurple),
                const SizedBox(width: 12),
                Text(date == null ? '-' : fmtDateLong(date), style: const TextStyle(fontSize: 16)),
              ]),
              const SizedBox(height: 14),
              Row(children: [
                const Icon(Icons.access_time, color: pvPurple),
                const SizedBox(width: 12),
                Expanded(child: Text('${a['timeSlot'] ?? (date == null ? '-' : fmtClock(date))}', style: const TextStyle(fontSize: 16))),
              ]),
              const SizedBox(height: 14),
              Row(children: [
                Icon(Icons.check_circle, color: statusColor(status)),
                const SizedBox(width: 12),
                StatusChip(label: status == 'accepted' ? 'Confirmed' : statusLabel(status), color: statusColor(status)),
              ]),
            ]),
          ),
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(color: pvLavender, borderRadius: BorderRadius.circular(18)),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: const [
                Icon(Icons.description, color: pvPurple),
                SizedBox(width: 10),
                Text('Consultation Summary', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
              ]),
              const SizedBox(height: 10),
              Text(completed && summary.isNotEmpty ? summary : 'Reason: ${a['reason'] ?? 'Consultation'}', style: const TextStyle(fontSize: 15)),
            ]),
          ),
          const SizedBox(height: 22),
          PvButton(
            label: 'View Prescription',
            icon: Icons.description_outlined,
            onPressed: completed
                ? () => Navigator.push(context, MaterialPageRoute(builder: (_) => PrescriptionScreen(appointmentId: appointmentId)))
                : null,
          ),
          if (!completed)
            const Padding(
              padding: EdgeInsets.only(top: 8),
              child: Center(child: Text('The prescription appears after the consultation is completed.', style: TextStyle(color: Colors.black54, fontSize: 12))),
            ),
        ]);
      },
    ),
  );
}

/// Screen 4 of the consultation design: "Prescription & Diagnosis".
/// The veterinarian fills it in (editable) and the owner views it read-only.
class PrescriptionScreen extends StatefulWidget {
  final String appointmentId;
  final bool editable;
  const PrescriptionScreen({super.key, required this.appointmentId, this.editable = false});
  @override
  State<PrescriptionScreen> createState() => _PrescriptionScreenState();
}

class _PrescriptionScreenState extends State<PrescriptionScreen> {
  final _diagnosis = TextEditingController();
  final _prescription = TextEditingController();
  final _newStep = TextEditingController();
  final List<String> _plan = [];
  Map<String, dynamic>? _a;
  bool _loading = true, _saving = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _diagnosis.dispose();
    _prescription.dispose();
    _newStep.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    try {
      final d = await _apptRef(widget.appointmentId).get();
      final a = d.data() ?? {};
      _a = a;
      _diagnosis.text = '${a['diagnosis'] ?? ''}';
      _prescription.text = '${a['prescription'] ?? ''}';
      final plan = a['treatmentPlan'];
      if (plan is List) {
        _plan.addAll(plan.map((e) => '$e'));
      } else if ('${a['treatment'] ?? ''}'.trim().isNotEmpty) {
        _plan.addAll('${a['treatment']}'.split('\n').where((s) => s.trim().isNotEmpty));
      }
    } catch (e) {
      if (mounted) pvSnack(context, 'Could not load consultation: $e');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  void _addStep() {
    final t = _newStep.text.trim();
    if (t.isEmpty) return;
    setState(() {
      _plan.add(t);
      _newStep.clear();
    });
  }

  Future<void> _save() async {
    final a = _a;
    if (a == null) return;
    if (_diagnosis.text.trim().isEmpty) {
      pvSnack(context, 'Enter the diagnosis.');
      return;
    }
    if (_newStep.text.trim().isNotEmpty) _addStep();
    setState(() => _saving = true);
    try {
      final db = FirebaseFirestore.instance;
      final diagnosis = _diagnosis.text.trim();
      final treatment = _plan.join('\n');
      final summary = '$diagnosis. ${_plan.take(2).join('. ')}'.trim();
      final record = {
        'appointmentId': widget.appointmentId,
        'ownerId': a['ownerId'],
        'petId': a['petId'],
        'petName': a['petName'],
        'veterinarianId': a['veterinarianId'],
        'diagnosis': diagnosis,
        'treatment': treatment,
        'treatmentPlan': _plan,
        'prescription': _prescription.text.trim(),
        'createdAt': FieldValue.serverTimestamp(),
      };
      final existing = '${a['medicalRecordId'] ?? ''}';
      String recordId = existing;
      if (existing.isNotEmpty) {
        record.remove('createdAt');
        await db.collection('medicalRecords').doc(existing).update(record);
      } else {
        recordId = (await db.collection('medicalRecords').add(record)).id;
      }
      await _apptRef(widget.appointmentId).update({
        'status': 'completed',
        'diagnosis': diagnosis,
        'treatment': treatment,
        'treatmentPlan': _plan,
        'prescription': _prescription.text.trim(),
        'summary': summary,
        'medicalRecordId': recordId,
        'completedAt': FieldValue.serverTimestamp(),
      });
      if (!mounted) return;
      Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => ConsultationSummaryScreen(appointmentId: widget.appointmentId)));
    } catch (e) {
      pvSnack(context, 'Could not save the record: $e');
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Widget _card({required IconData icon, required String title, required Widget child}) => Container(
    margin: const EdgeInsets.only(bottom: 14),
    padding: const EdgeInsets.all(16),
    decoration: BoxDecoration(color: pvLavender, borderRadius: BorderRadius.circular(18)),
    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Row(children: [
        Icon(icon, color: pvPurple, size: 30),
        const SizedBox(width: 12),
        Text(title, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
      ]),
      const SizedBox(height: 10),
      child,
    ]),
  );

  @override
  Widget build(BuildContext context) {
    final edit = widget.editable;
    return Scaffold(
      backgroundColor: const Color(0xFFF7F5FD),
      appBar: AppBar(
        backgroundColor: const Color(0xFFF7F5FD),
        title: const Text('Prescription & Diagnosis', style: TextStyle(fontWeight: FontWeight.w700)),
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator(color: pvPurple))
          : ListView(padding: const EdgeInsets.fromLTRB(18, 4, 18, 24), children: [
        _card(
          icon: Icons.monitor_heart_outlined,
          title: 'Diagnosis',
          child: edit
              ? TextField(controller: _diagnosis, decoration: const InputDecoration(hintText: 'e.g. Skin Allergy'))
              : Text(_diagnosis.text.isEmpty ? '-' : _diagnosis.text, style: const TextStyle(fontSize: 16)),
        ),
        _card(
          icon: Icons.pets,
          title: 'Treatment Plan',
          child: Column(children: [
            if (_plan.isEmpty && !edit) const Align(alignment: Alignment.centerLeft, child: Text('-')),
            for (var i = 0; i < _plan.length; i++)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 5),
                child: Row(children: [
                  const Icon(Icons.check, color: pvGreen),
                  const SizedBox(width: 10),
                  Expanded(child: Text(_plan[i], style: const TextStyle(fontSize: 15))),
                  if (edit) InkWell(onTap: () => setState(() => _plan.removeAt(i)), child: const Icon(Icons.close, size: 18, color: Colors.black45)),
                ]),
              ),
            if (edit)
              TextField(
                controller: _newStep,
                onSubmitted: (_) => _addStep(),
                decoration: InputDecoration(
                  hintText: 'Add a treatment step',
                  suffixIcon: IconButton(icon: const Icon(Icons.add_circle, color: pvPurple), onPressed: _addStep),
                ),
              ),
          ]),
        ),
        _card(
          icon: Icons.description,
          title: 'Prescription',
          child: edit
              ? TextField(controller: _prescription, maxLines: 3, decoration: const InputDecoration(hintText: 'e.g. Antibiotic Ointment (Apply twice daily)'))
              : Text(_prescription.text.isEmpty ? 'Not provided' : _prescription.text, style: const TextStyle(fontSize: 16)),
        ),
        if (edit) ...[
          const SizedBox(height: 8),
          PvButton(label: 'Save Record', busy: _saving, onPressed: _save),
        ],
      ]),
    );
  }
}

/// Screen 5 of the consultation design: "Consultation Summary" (Consultation Completed!).
class ConsultationSummaryScreen extends StatelessWidget {
  final String appointmentId;
  const ConsultationSummaryScreen({super.key, required this.appointmentId});
  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: const Color(0xFFF7F5FD),
    appBar: AppBar(
      backgroundColor: const Color(0xFFF7F5FD),
      automaticallyImplyLeading: false,
      title: const Text('Consultation Summary', style: TextStyle(fontWeight: FontWeight.w700)),
    ),
    body: StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
      stream: _apptRef(appointmentId).snapshots(),
      builder: (context, snap) {
        final a = snap.data?.data() ?? {};
        final date = tsToDate(a['appointmentDate']);
        return Padding(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
          child: Column(children: [
            const SizedBox(height: 18),
            const PvSuccessCircle(color: pvGreen, size: 104),
            const SizedBox(height: 22),
            const Text('Consultation Completed!', style: TextStyle(fontSize: 25, fontWeight: FontWeight.w800, color: pvInk)),
            const SizedBox(height: 8),
            const Text('Your consultation record\nhas been saved successfully.', textAlign: TextAlign.center, style: TextStyle(fontSize: 16)),
            const SizedBox(height: 24),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(color: pvLavender, borderRadius: BorderRadius.circular(18)),
              child: Column(children: [
                const Text('Summary', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
                const SizedBox(height: 10),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(14)),
                  child: Row(children: [
                    VetAvatar(url: '${a['vetPhotoUrl'] ?? ''}', radius: 28),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Text('${a['veterinarianName'] ?? 'Veterinarian'}', style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800)),
                        Text(date == null ? '' : '${fmtDateLong(date)} • ${fmtClock(date)}', style: const TextStyle(color: Colors.black54)),
                      ]),
                    ),
                  ]),
                ),
              ]),
            ),
            const Spacer(),
            PvButton(
              label: 'Back to Home',
              onPressed: () {
                context.read<NavigationProvider>().select(0);
                Navigator.of(context).popUntil((r) => r.isFirst);
              },
            ),
          ]),
        );
      },
    ),
  );
}

/// "Send Message to Veterinarian": choose one of the owner's accepted consultations and open the chat.
Future<void> sendMessageToVeterinarian(BuildContext context) async {
  final user = FirebaseAuth.instance.currentUser;
  if (user == null) return;
  try {
    final s = await FirebaseFirestore.instance.collection('appointments').where('ownerId', isEqualTo: user.uid).get();
    if (!context.mounted) return;
    final open = s.docs.where((d) => _chatOpen('${d.data()['status'] ?? 'pending'}')).toList()
      ..sort((a, b) => (tsToDate(b.data()['appointmentDate']) ?? DateTime(2000)).compareTo(tsToDate(a.data()['appointmentDate']) ?? DateTime(2000)));
    if (open.isEmpty) {
      pvSnack(context, 'You can message a veterinarian once an appointment is accepted.');
      return;
    }
    if (open.length == 1) {
      openConsultationChat(context, open.first.id);
      return;
    }
    final id = await showModalBottomSheet<String>(
      context: context,
      showDragHandle: true,
      builder: (ctx) => SafeArea(
        child: ListView(shrinkWrap: true, children: [
          const Padding(padding: EdgeInsets.fromLTRB(20, 0, 20, 8), child: Text('Message a veterinarian', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800))),
          for (final d in open)
            ListTile(
              leading: VetAvatar(url: '${d.data()['vetPhotoUrl'] ?? ''}', radius: 22),
              title: Text('${d.data()['veterinarianName'] ?? 'Veterinarian'}'),
              subtitle: Text('Pet: ${d.data()['petName'] ?? ''}'),
              onTap: () => Navigator.pop(ctx, d.id),
            ),
        ]),
      ),
    );
    if (id != null && context.mounted) openConsultationChat(context, id);
  } catch (e) {
    if (context.mounted) pvSnack(context, 'Could not load consultations: $e');
  }
}
