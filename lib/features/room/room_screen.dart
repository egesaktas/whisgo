import 'dart:math';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:supabase_flutter/supabase_flutter.dart' hide Session;

import '../../core/session.dart';
import '../../core/theme.dart';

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
  static const Color _pineGreen = Color(0xFF2E6F52);

  String? _createdCode = Session.roomCode;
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
        backgroundColor: isError ? WhisgoColors.primary : _pineGreen,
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
          .insert({'code': code, 'card_size': _selectedGridSize})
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

  InputDecoration _inputDecoration(String hint) {
    return InputDecoration(
      hintText: hint,
      hintStyle: const TextStyle(color: WhisgoColors.muted),
      filled: true,
      fillColor: WhisgoColors.background,
      counterText: '',
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(
          color: WhisgoColors.primary.withValues(alpha: 0.65),
        ),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: WhisgoColors.accent, width: 1.5),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: WhisgoColors.background,
      appBar: AppBar(
        backgroundColor: WhisgoColors.surface,
        foregroundColor: WhisgoColors.text,
        elevation: 0,
        title: const Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.auto_awesome, size: 18, color: WhisgoColors.accent),
            SizedBox(width: 8),
            Text(
              'Whisgo - Oda',
              style: TextStyle(fontWeight: FontWeight.w700, letterSpacing: 0.4),
            ),
          ],
        ),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(1),
          child: Container(
            height: 1,
            color: WhisgoColors.primary.withValues(alpha: 0.45),
          ),
        ),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Whisgo başlık + altın çerçeve + ışıklar
              Container(
                padding: const EdgeInsets.symmetric(vertical: 18, horizontal: 16),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [
                      WhisgoColors.primary.withValues(alpha: 0.72),
                      WhisgoColors.surface,
                    ],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: WhisgoColors.accent, width: 1.4),
                  boxShadow: [
                    BoxShadow(
                      color: WhisgoColors.accent.withValues(alpha: 0.16),
                      blurRadius: 16,
                      spreadRadius: 1,
                    ),
                  ],
                ),
                child: Column(
                  children: [
                    const Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.auto_awesome, size: 16, color: WhisgoColors.accent),
                        SizedBox(width: 10),
                        Text(
                          'WHISGO',
                          style: TextStyle(
                            color: WhisgoColors.accent,
                            fontSize: 24,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 4,
                          ),
                        ),
                        SizedBox(width: 10),
                        Icon(Icons.auto_awesome, size: 16, color: WhisgoColors.accent),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Yeni Yıl Tombala Odası',
                      style: TextStyle(
                        color: WhisgoColors.text.withValues(alpha: 0.85),
                        fontSize: 13,
                        letterSpacing: 0.8,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),

              // Oyuncu adı + boyut seçici + Oda Kur
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: WhisgoColors.surface,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: WhisgoColors.primary.withValues(alpha: 0.55),
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const Text(
                      'Oyuncu Adın',
                      style: TextStyle(
                        color: WhisgoColors.text,
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 8),
                    TextField(
                      controller: _nameController,
                      style: const TextStyle(color: WhisgoColors.text),
                      textInputAction: TextInputAction.next,
                      decoration: _inputDecoration('Örn: Semih'),
                    ),
                    const SizedBox(height: 16),
                    const Text(
                      'Kart Boyutu',
                      style: TextStyle(
                        color: WhisgoColors.muted,
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 8),
                    _buildGridSizeSelector(),
                    const SizedBox(height: 16),
                    ElevatedButton.icon(
                      onPressed: _isLoading ? null : _createRoom,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: WhisgoColors.primary,
                        foregroundColor: WhisgoColors.text,
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                          side: const BorderSide(color: WhisgoColors.accent, width: 1),
                        ),
                      ),
                      icon: const Icon(Icons.add_circle_outline),
                      label: const Text(
                        'Oda kur',
                        style: TextStyle(fontWeight: FontWeight.w700, fontSize: 15),
                      ),
                    ),
                  ],
                ),
              ),

              if (_createdCode != null) ...[
                const SizedBox(height: 16),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                  decoration: BoxDecoration(
                    color: WhisgoColors.surface,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: WhisgoColors.accent, width: 1.2),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Aktif Oda Kodu',
                            style: TextStyle(
                              color: WhisgoColors.muted,
                              fontSize: 12,
                            ),
                          ),
                          Text(
                            _createdCode!,
                            style: const TextStyle(
                              color: WhisgoColors.accent,
                              fontSize: 22,
                              fontWeight: FontWeight.bold,
                              letterSpacing: 3,
                            ),
                          ),
                        ],
                      ),
                      IconButton(
                        onPressed: _copyCode,
                        color: WhisgoColors.accent,
                        icon: const Icon(Icons.copy),
                        tooltip: 'Kodu kopyala',
                      ),
                    ],
                  ),
                ),
              ],

              const SizedBox(height: 18),

              // Oda Kodu ile Katıl
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: WhisgoColors.surface,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: WhisgoColors.primary.withValues(alpha: 0.55),
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const Text(
                      'Oda Kodu ile Katıl',
                      style: TextStyle(
                        color: WhisgoColors.text,
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 8),
                    TextField(
                      controller: _codeController,
                      style: const TextStyle(
                        color: WhisgoColors.accent,
                        letterSpacing: 2,
                        fontWeight: FontWeight.w600,
                      ),
                      maxLength: 6,
                      textCapitalization: TextCapitalization.characters,
                      decoration: _inputDecoration('6 karakterli kod'),
                    ),
                    const SizedBox(height: 12),
                    OutlinedButton.icon(
                      onPressed: _isLoading ? null : _joinRoom,
                      style: OutlinedButton.styleFrom(
                        foregroundColor: WhisgoColors.accent,
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        side: const BorderSide(color: WhisgoColors.accent, width: 1.4),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      icon: const Icon(Icons.login, color: WhisgoColors.accent),
                      label: const Text(
                        'Katıl',
                        style: TextStyle(
                          color: WhisgoColors.accent,
                          fontWeight: FontWeight.w700,
                          fontSize: 15,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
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
                      ? WhisgoColors.primary
                      : WhisgoColors.background,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: isSelected
                        ? WhisgoColors.accent
                        : WhisgoColors.primary.withValues(alpha: 0.45),
                    width: isSelected ? 1.8 : 1,
                  ),
                ),
                child: Center(
                  child: Text(
                    '${size}x$size',
                    style: TextStyle(
                      color: isSelected
                          ? WhisgoColors.accent
                          : WhisgoColors.muted,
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