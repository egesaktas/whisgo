import 'dart:math';
import 'package:material_ui/material_ui.dart';

import 'package:flutter/services.dart';
import 'package:supabase_flutter/supabase_flutter.dart' hide Session;

import '../../core/session.dart';


class RoomScreen extends StatefulWidget {
  const RoomScreen({super.key});

  @override
  State<RoomScreen> createState() => _RoomScreenState();
}

class _RoomScreenState extends State<RoomScreen> {
  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _codeController = TextEditingController();

  // 0, O, 1, I gibi karışan karakterler çıkarılmış alfabe
  static const String _codeChars = 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789';

  String? _createdCode;
  bool _isLoading = false;
int _selectedGridSize = 4;
  SupabaseClient get _supabase => Supabase.instance.client;

  @override
  void dispose() {
    _nameController.dispose();
    _codeController.dispose();
    super.dispose();
  }

  /// 6 karakterli, karışmayan rastgele oda kodu üretir
  String _generateRoomCode() {
    final random = Random.secure();
    return List.generate(
      6,
      (_) => _codeChars[random.nextInt(_codeChars.length)],
    ).join();
  }

  void _showMessage(String message, {bool isError = true}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: isError ? Colors.red.shade700 : Colors.green.shade700,
      ),
    );
  }

  String? _validateName() {
    final name = _nameController.text.trim();
    if (name.isEmpty) {
      _showMessage('Lütfen önce adını gir.');
      return null;
    }
    return name;
  }

  /// Kullanıcı henüz giriş yapmadıysa anonim giriş yapar
  Future<User> _ensureSignedIn() async {
    final currentUser = _supabase.auth.currentUser;
    if (currentUser != null) return currentUser;

    final response = await _supabase.auth.signInAnonymously();
    final user = response.user;
    if (user == null) {
      throw Exception('Anonim giriş yapılamadı.');
    }
    return user;
  }

  /// Supabase'de yeni oda kurar ve oyuncuyu ekler
  Future<void> _createRoom() async {
    final name = _validateName();
    if (name == null) return;

    setState(() => _isLoading = true);

    try {
      final user = await _ensureSignedIn();
      final code = _generateRoomCode();

      final room = await _supabase
          .from('rooms')
          .insert({'code': code})
          .select('id, code')
          .single();

      final roomId = room['id'] as String;
      final roomCode = room['code'] as String;

      final player = await _supabase
          .from('players')
          .insert({
            'room_id': roomId,
            'user_id': user.id,
            'name': name,
          })
          .select('id, name')
          .single();

      Session.setSession(
        roomId: roomId,
        roomCode: roomCode,
        playerId: player['id'] as String,
        playerName: player['name'] as String,
      );

      if (!mounted) return;
      setState(() {
        _createdCode = roomCode;
        _isLoading = false;
      });

      _showMessage('Oda kuruldu! Kod: $roomCode', isError: false);
    } on PostgrestException catch (e) {
      if (!mounted) return;
      setState(() => _isLoading = false);
      _showMessage('Oda kurulamadı: ${e.message}');
    } catch (_) {
      if (!mounted) return;
      setState(() => _isLoading = false);
      _showMessage('İnternet bağlantını kontrol edip tekrar dene.');
    }
  }

  /// join_room_by_code RPC fonksiyonu ile odaya katılır
  Future<void> _joinRoom() async {
    final name = _validateName();
    if (name == null) return;

    final code = _codeController.text.trim().toUpperCase();
    if (code.length != 6) {
      _showMessage('Lütfen 6 karakterli geçerli bir oda kodu gir.');
      return;
    }

    setState(() => _isLoading = true);

    try {
      await _ensureSignedIn();

      final result = await _supabase.rpc(
        'join_room_by_code',
        params: {
          'p_code': code,
          'p_name': name,
        },
      );

      if (result == null) {
        if (!mounted) return;
        setState(() => _isLoading = false);
        _showMessage('Bu koda ait bir oda bulunamadı.');
        return;
      }

      // RPC tek bir satır (Map) veya liste döndürebilir
      final data = result is List
          ? (result.isNotEmpty ? result.first as Map<String, dynamic> : null)
          : result as Map<String, dynamic>?;

      if (data == null) {
        if (!mounted) return;
        setState(() => _isLoading = false);
        _showMessage('Bu koda ait bir oda bulunamadı.');
        return;
      }

      final roomId = (data['room_id'] ?? data['id']) as String;
      final playerId = (data['player_id'] ?? data['id']) as String;

      Session.setSession(
        roomId: roomId,
        roomCode: code,
        playerId: playerId,
        playerName: name,
      );

      if (!mounted) return;
      setState(() {
        _createdCode = code;
        _isLoading = false;
      });

      _showMessage('Odaya katıldın: $code', isError: false);
    } on PostgrestException catch (e) {
      if (!mounted) return;
      setState(() => _isLoading = false);
      _showMessage('Odaya katılınamadı: ${e.message}');
    } catch (_) {
      if (!mounted) return;
      setState(() => _isLoading = false);
      _showMessage('İnternet bağlantını kontrol edip tekrar dene.');
    }
  }

  Future<void> _copyCode() async {
    if (_createdCode == null) return;
    await Clipboard.setData(ClipboardData(text: _createdCode!));
    _showMessage('Oda kodu kopyalandı: $_createdCode', isError: false);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF120B0E),
      appBar: AppBar(title: const Text('Whisgo - Oda')),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text(
                'Oyuncu Adın',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
              ),
              const SizedBox(height: 8),
              TextField(
                controller: _nameController,
                textInputAction: TextInputAction.next,
                decoration: const InputDecoration(
                  hintText: 'Örn: Semih',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 20),
              ElevatedButton.icon(
                onPressed: _isLoading ? null : _createRoom,
                icon: const Icon(Icons.add_circle_outline),
                label: const Text('Oda kur'),
              ),
              if (_createdCode != null) ...[
                const SizedBox(height: 16),
                Card(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 12,
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Aktif Oda Kodu',
                              style: TextStyle(fontSize: 12),
                            ),
                            Text(
                              _createdCode!,
                              style: const TextStyle(
                                fontSize: 22,
                                fontWeight: FontWeight.bold,
                                letterSpacing: 3,
                              ),
                            ),
                          ],
                        ),
                        IconButton(
                          onPressed: _copyCode,
                          icon: const Icon(Icons.copy),
                          tooltip: 'Kodu kopyala',
                        ),
                      ],
                    ),
                  ),
                ),
              ],
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 20),
                child: Divider(),
              ),
              const Text(
                'Oda Kodu ile Katıl',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
              ),
              const SizedBox(height: 8),
              TextField(
                controller: _codeController,
                maxLength: 6,
                textCapitalization: TextCapitalization.characters,
                decoration: const InputDecoration(
                  hintText: '6 karakterli kod',
                  border: OutlineInputBorder(),
                  counterText: '',
                ),
              ),
              const SizedBox(height: 12),
              OutlinedButton.icon(
                onPressed: _isLoading ? null : _joinRoom,
                icon: const Icon(Icons.login),
                label: const Text('Katıl'),
              ),
              const SizedBox(height: 14),
              _buildGridSizeSelector(),
            ],
          ),
        ),
      ),
    );
  }

Widget _buildGridSizeSelector() {
    const sizes = [3, 4, 5];
    return Row(
      children: sizes.map((size) {
        final isSelected = _selectedGridSize == size;
        return Expanded(
          child: Padding(
            padding: EdgeInsets.only(right: size == 5 ? 0 : 8),
            child: InkWell(
              borderRadius: BorderRadius.circular(12),
              onTap: () => setState(() => _selectedGridSize = size),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 160),
                padding: const EdgeInsets.symmetric(vertical: 12),
                decoration: BoxDecoration(
                  color: isSelected
                      ? const Color(0xFF7A1C3A)
                      : const Color(0xFF1A0D12),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: isSelected
                        ? const Color(0xFFD4AF37)
                        : const Color(0xFF4A2530),
                    width: isSelected ? 1.8 : 1,
                  ),
                ),
                child: Center(
                  child: Text(
                    '${size}x$size',
                    style: TextStyle(
                      color: isSelected
                          ? const Color(0xFFFFF3D6)
                          : const Color(0xFFD8C3C8),
                      fontWeight: FontWeight.w700,
                      fontSize: 15,
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
      }).toList(),
    );
  }
}