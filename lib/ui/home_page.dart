import 'dart:io';
import 'dart:async';
import 'dart:convert';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:path_provider/path_provider.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:audioplayers/audioplayers.dart';
import 'package:record/record.dart';
import '../services/elevenlabs_service.dart';
import '../services/deepgram_service.dart';
import '../services/word_scorer.dart';
import '../platform/recorder.dart';
import 'dart:ui';
import 'package:video_player/video_player.dart';

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  final _textController = TextEditingController();
  final _record = AudioRecorder();
  late final AppRecorder _appRecorder;
  final _player = AudioPlayer();
  final _service = ElevenLabsService();
  final _deepgramService = DeepgramService(apiKey: '3c6cb0fb7e129afc8ec4913f3d47c8508f9450c3');

  bool _isRecording = false;
  String? _recordPath;
  String _transcript = '';
  bool _busy = false;
  Duration _elapsed = Duration.zero;
  Timer? _timer;
  late VideoPlayerController _idleVideoController;
  bool _idleVideoReady = false;
  VideoPlayerController? _speakingVideoController;
  bool _speakingVideoReady = false;
  Uint8List? _recordedAudioBytes;
  String? _recordedAudioMimeType;
  List<WordScore> _wordScores = [];
  int _totalScore = 0;
  double _scorePercentage = 0.0;
  bool _showScoreTable = false;

  final List<String> sentences = [
    'I woke up early this morning',
    'She is studying computer engineering at university',
    'They went to the cinema last night',
    'I usually drink coffee before work',
    'We are planning a trip to Italy next summer',
    'He doesn’t like spicy food',
    'Can you help me with this project?',
    'The weather is getting colder these days',
    'I have never seen such a beautiful sunset',
    'Let’s watch a movie together tonight'
  ];
  int selectedIndex = 0;
  String? _lastTranscript;
  final List<String> avatarHistory = [];

  // Cümleden dosya adı map'i
  final Map<int, String> videoMap = {
    0: 'assets/nadia_first_sentence.mp4',
    1: 'assets/nadia_sentence_2.mp4',
    2: 'assets/nadia_sentence_3.mp4',
    3: 'assets/nadia_sentence_4.mp4',
    4: 'assets/nadia_sentence_5.mp4',
    5: 'assets/nadia_sentence_6.mp4',
    6: 'assets/nadia_sentence_7.mp4',
    7: 'assets/nadia_sentence_8.mp4',
    8: 'assets/nadia_sentence_9.mp4',
    9: 'assets/nadia_sentence_10.mp4',
  };

  @override
  void dispose() {
    _textController.dispose();
    _player.dispose();
    _timer?.cancel();
    _idleVideoController.removeListener(_onIdleVideoStatusChanged);
    _idleVideoController.dispose();
    _speakingVideoController?.dispose();
    super.dispose();
  }

  @override
  void initState() {
    super.initState();
    _appRecorder = createRecorder();
    // Idle avatar videosu için
    _initializeIdleVideo();
  }

  Future<void> _initializeIdleVideo() async {
    try {
      _idleVideoController = VideoPlayerController.asset('assets/nadia_idle.mp4')
        ..setLooping(true);
      
      await _idleVideoController.initialize();
      
      if (mounted) {
        setState(() {
          _idleVideoReady = true;
        });
        _idleVideoController.play();
        
        // Video bittiğinde tekrar başlat
        _idleVideoController.addListener(_onIdleVideoStatusChanged);
      }
    } catch (e) {
      print('Idle video initialize hatası: $e');
      if (mounted) {
        setState(() {
          _idleVideoReady = false;
        });
        // Hata durumunda tekrar dene
        Future.delayed(const Duration(seconds: 2), () {
          if (mounted && !_idleVideoReady) {
            _initializeIdleVideo();
          }
        });
      }
    }
  }

  void _onIdleVideoStatusChanged() {
    if (_idleVideoController.value.hasError) {
      print('Idle video hatası: ${_idleVideoController.value.errorDescription}');
      return;
    }
    
    if (_idleVideoReady && 
        !_speakingVideoReady && 
        _idleVideoController.value.isInitialized &&
        !_idleVideoController.value.isPlaying &&
        _idleVideoController.value.position >= _idleVideoController.value.duration) {
      // Video bitti, tekrar başlat
      _idleVideoController.seekTo(Duration.zero);
      _idleVideoController.play();
    }
  }

  String _formatDuration(Duration d) {
    final mm = d.inMinutes.remainder(60).toString().padLeft(2, '0');
    final ss = d.inSeconds.remainder(60).toString().padLeft(2, '0');
    return '$mm:$ss';
  }

  Future<void> _ensurePermissions() async {
    if (kIsWeb) return;
    final mic = await Permission.microphone.request();
    if (mic.isDenied) throw Exception('Mikrofon izni gerekli');
  }

  Future<void> _toggleRecord() async {
    try {
      await _ensurePermissions();
      if (!_isRecording) {
        await _appRecorder.start();
        _elapsed = Duration.zero;
        _timer?.cancel();
        _timer = Timer.periodic(const Duration(seconds: 1), (_) {
          setState(() => _elapsed += const Duration(seconds: 1));
        });
        setState(() {
          _isRecording = true;
          _showScoreTable = false;
          _wordScores = [];
          _transcript = '';
        });
      } else {
        final rec = await _appRecorder.stopAndGetBytes();
        setState(() => _isRecording = false);
        _timer?.cancel();
        if (rec != null) {
          // Kaydedilen sesi sakla
          setState(() {
            _recordedAudioBytes = rec.bytes;
            _recordedAudioMimeType = rec.mimeType;
          });
          
          setState(() => _busy = true);
          try {
            // Deepgram ile transkripsiyon ve kelime detayları al
            final spokenText = await _deepgramService.speechBytesToText(
              bytes: rec.bytes,
              mimeType: rec.mimeType,
            );
            final wordDetails = await _deepgramService.speechBytesToTextWithWords(
              bytes: rec.bytes,
              mimeType: rec.mimeType,
            );
            
            if (!mounted) return;
            
            // Kelime karşılaştırma ve puanlama
            final correctText = sentences[selectedIndex];
            final scores = WordScorer.compareWords(
              spokenText: spokenText,
              correctText: correctText,
              wordDetails: wordDetails,
            );
            
            final totalScore = WordScorer.calculateTotalScore(scores);
            final maxScore = WordScorer.calculateMaxScore(scores);
            final percentage = WordScorer.calculatePercentage(totalScore, maxScore);
            
            setState(() {
              _transcript = spokenText;
              _wordScores = scores;
              _totalScore = totalScore;
              _scorePercentage = percentage;
              _showScoreTable = true;
            });
          } catch (e) {
            if (!mounted) return;
            ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Transkripsiyon hatasi: $e')));
            setState(() {
              _showScoreTable = false;
            });
          } finally {
            if (mounted) setState(() => _busy = false);
          }
        }
      }
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Kayit hatasi: $e')));
    }
  }

  Future<void> _doTts() async {
    final text = _textController.text.trim();
    if (text.isEmpty) return;
    setState(() => _busy = true);
    try {
      final bytes = await _service.textToSpeech(text: text);
      if (kIsWeb) {
        final dataUri = 'data:audio/mpeg;base64,' + base64Encode(bytes);
        await _player.play(UrlSource(dataUri));
      } else {
        await _player.play(BytesSource(bytes));
      }
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('TTS hatasi: $e')));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _playRecordedAudio() async {
    if (_recordedAudioBytes == null || _recordedAudioMimeType == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Henüz kaydedilmiş ses yok'))
      );
      return;
    }
    setState(() => _busy = true);
    try {
      if (kIsWeb) {
        // Web için base64 data URI oluştur
        final dataUri = 'data:$_recordedAudioMimeType;base64,' + base64Encode(_recordedAudioBytes!);
        await _player.play(UrlSource(dataUri));
      } else {
        // Mobil/Desktop için bytes'tan direkt oynat
        await _player.play(BytesSource(_recordedAudioBytes!));
      }
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Ses oynatma hatasi: $e'))
      );
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _avatarSpeak(String sentence) async {
    setState(() => _busy = true);
    try {
      final videoFile = videoMap[selectedIndex];
      if (videoFile != null) {
        // Idle video'yu pause et
        if (_idleVideoReady && _idleVideoController.value.isInitialized && _idleVideoController.value.isPlaying) {
          _idleVideoController.pause();
        }
        if (_speakingVideoController != null) {
          await _speakingVideoController!.dispose();
          _speakingVideoController = null;
        }
        _speakingVideoController = VideoPlayerController.asset(videoFile)
          ..setVolume(1.0)
          ..initialize().then((_) {
            if (mounted) {
              setState(() {
                _speakingVideoReady = true;
                _speakingVideoController?.play();
              });
              void onVideoEnd() {
                if (_speakingVideoController != null && mounted) {
                  final position = _speakingVideoController!.value.position;
                  final duration = _speakingVideoController!.value.duration;
                  final isCompleted = duration.inMilliseconds > 0 && 
                      position.inMilliseconds >= duration.inMilliseconds - 200;
                  if (isCompleted && !_speakingVideoController!.value.isPlaying) {
                    print('Video bitti, idle videoya dönülüyor...');
                    _speakingVideoController?.removeListener(onVideoEnd);
                    setState(() {
                      _speakingVideoReady = false;
                    });
                    _speakingVideoController?.dispose();
                    _speakingVideoController = null;
                    // Idle videoya geri dön
                    if (mounted && _idleVideoReady && _idleVideoController.value.isInitialized) {
                      _idleVideoController.seekTo(Duration.zero);
                      _idleVideoController.play();
                      print('Idle video başlatıldı');
                    } else if (mounted && !_idleVideoReady) {
                      // Idle video hazır değilse tekrar initialize et
                      _initializeIdleVideo();
                    }
                  }
                }
              }
              _speakingVideoController?.addListener(onVideoEnd);
            }
          }).catchError((error) {
            print('Video yüklenemedi: $error');
            if (mounted && _idleVideoReady && _idleVideoController.value.isInitialized) {
              _idleVideoController.seekTo(Duration.zero);
              _idleVideoController.play();
            } else if (mounted && !_idleVideoReady) {
              _initializeIdleVideo();
            }
          });
      } else {
        // Hiç video yoksa sadece idle video devam etsin.
        if (_idleVideoReady && _idleVideoController.value.isInitialized) {
          _idleVideoController.seekTo(Duration.zero);
          _idleVideoController.play();
        } else if (!_idleVideoReady) {
          _initializeIdleVideo();
        }
      }
      setState(() {
        avatarHistory.insert(0, sentence);
      });
    } catch (e) {
      print('Avatar video error: $e');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cardText = sentences[selectedIndex];
    final double screenW = MediaQuery.of(context).size.width;
    return Scaffold(
      extendBody: true,
      body: Stack(
        children: [
          // PEMBE GRADIENT ARKA PLAN
          Container(
            width: double.infinity,
            height: double.infinity,
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                colors: [
                  Color(0xFFFFD1E6), // Açık pembemsi/lavanta
                  Color(0xFFF3D1F7), // çok hafif mor-pembe
                  Color(0xFFFEEAFC), // pudra pastel pembesi
                  Color(0xFFFFF8FC), // neredeyse beyaz
                ],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
            ),
          ),
          SafeArea(
            child: SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                // NADIA BAŞLIĞI VE AVATAR VİDEO ALANI
                Padding(
                  padding: const EdgeInsets.only(top: 20.0, bottom: 0),
                  child: Center(
                    child: Column(
                      children: [
                        // Modern başlık
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 34, vertical: 12),
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(32),
                            boxShadow: [
                              BoxShadow(
                                color: Color(0xFFFFB1D2).withOpacity(0.17),
                                blurRadius: 35, spreadRadius: 7, offset: Offset(0,8)
                              ),
                            ],
                            gradient: const LinearGradient(
                              colors: [Color(0xFFFECFEF), Color(0xFFE9DAF8)],
                              begin: Alignment.topLeft,
                              end: Alignment.bottomRight,
                            ),
                          ),
                          child: const Text(
                            'NADIA',
                            style: TextStyle(
                              fontFamily: 'Montserrat',
                              color: Color(0xFFBC7CF5),
                              fontWeight: FontWeight.w900,
                              letterSpacing: 7,
                              fontSize: 30,
                              shadows: [
                                Shadow(color: Color(0x33FBB8DE), blurRadius: 18, offset: Offset(0,3)),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(height: 18),
                        // VIDEO PENCERESİ - KARE VE BÜYÜK
                        Container(
                          width: 280,
                          height: 280,
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(24),
                            gradient: const LinearGradient(
                              colors: [Color(0xFFFFF0F7), Color(0xFFCFA8FA), Color(0xFFFFB1D2)],
                              begin: Alignment.bottomLeft,
                              end: Alignment.topRight,
                            ),
                            border: Border.all(color: Color(0xFFFFB1D2), width: 7.5),
                            boxShadow: [
                              BoxShadow(
                                color: Color(0xFFBC7CF5).withOpacity(0.16),
                                blurRadius: 26, spreadRadius: 2, offset: Offset(0,8)
                              ),
                            ],
                          ),
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(24),
                            child: _speakingVideoReady && _speakingVideoController != null && _speakingVideoController!.value.isInitialized
                              ? VideoPlayer(_speakingVideoController!)
                              : _idleVideoReady && _idleVideoController.value.isInitialized
                                ? VideoPlayer(_idleVideoController)
                                : const Center(
                                    child: CircularProgressIndicator(
                                      color: Color(0xFFBC7CF5),
                                    ),
                                  ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 30),
                // KAYDIRILABİLİR KARTLAR
                SizedBox(
                  height: 102,
                  width: screenW,
                  child: ListView.separated(
                    scrollDirection: Axis.horizontal,
                    padding: const EdgeInsets.symmetric(horizontal: 14),
                    itemCount: sentences.length,
                    separatorBuilder: (ctx, i) => const SizedBox(width: 17),
                    itemBuilder: (ctx, idx) {
                      final selected = idx == selectedIndex;
                      return GestureDetector(
                        onTap: () => setState(() => selectedIndex = idx),
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 300),
                          width: 220,
                          margin: EdgeInsets.symmetric(vertical: selected ? 0 : 8),
                          padding: const EdgeInsets.symmetric(vertical: 17, horizontal: 13),
                          decoration: BoxDecoration(
                            gradient: selected
                                ? const LinearGradient(
                                    colors: [Color(0xFFFFB1D2), Color(0xFFD7C7F9)],
                                    begin: Alignment.topLeft,
                                    end: Alignment.bottomRight)
                                : const LinearGradient(
                                    colors: [Color(0xFFFFF7FB), Color(0xFFF7F3FE)],
                                    begin: Alignment.topLeft,
                                    end: Alignment.bottomRight),
                            borderRadius: BorderRadius.circular(32),
                            boxShadow: [if(selected)
                              BoxShadow(color: Color(0xFFFFB1D2).withOpacity(0.14), blurRadius: 25, spreadRadius: 3, offset: Offset(0,7))],
                            border: Border.all(color: selected ? Color(0xFFD7C7F9) : Color(0xFFF9DCE5), width: 2),
                          ),
                          child: Center(
                            child: Text(
                              sentences[idx],
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                color: selected ? Color(0xFF7A225A) : Color(0xFFB888AC),
                                fontWeight: FontWeight.bold,
                                fontSize: 15.4,
                                letterSpacing: 0.6,
                                fontFamily: 'Montserrat',
                              ),
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                ),
                const SizedBox(height: 26),
                // ALT KUTUCUK (BUTONLAR)
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 12.0, vertical: 5),
                  child: Container(
                    constraints: const BoxConstraints(maxWidth: 540),
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(horizontal: 21, vertical: 25),
                    decoration: BoxDecoration(
                      color: Color(0xFFFEEAFC).withOpacity(0.95),
                      borderRadius: BorderRadius.circular(35),
                      border: Border.all(color: Color(0xFFD7C7F9), width: 1.9),
                      boxShadow: [BoxShadow(color: Color(0xFFFFB1D2).withOpacity(0.08), blurRadius: 28, spreadRadius: 3, offset: Offset(0,9))],
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          cardText,
                          textAlign: TextAlign.center,
                          style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: Color(0xFF8B3A6F), fontFamily: 'Montserrat'),
                        ),
                        const SizedBox(height: 12),
                        Column(
                          children: [
                            // İlk satır: Kaydet ve Dinle
                            Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Expanded(
                                  child: Padding(
                                    padding: const EdgeInsets.symmetric(horizontal: 6),
                                    child: ElevatedButton.icon(
                                      onPressed: _busy ? null : () async {
                                        setState(() => _transcript = '');
                                        await _toggleRecord();
                                        if (_transcript.isNotEmpty) _lastTranscript = _transcript;
                                      },
                                      icon: Icon(_isRecording ? Icons.stop : Icons.mic, color: Color(0xFFB1215B)),
                                      label: Text(_isRecording ? 'Stop' : 'Kaydet'),
                                    ),
                                  ),
                                ),
                                Expanded(
                                  child: Padding(
                                    padding: const EdgeInsets.symmetric(horizontal: 6),
                                    child: ElevatedButton.icon(
                                      onPressed: _busy ? null : () async { _textController.text = cardText; await _doTts(); },
                                      icon: const Icon(Icons.volume_up, color: Color(0xFFB1215B)),
                                      label: const Text('Dinle'),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 10),
                            // İkinci satır: Avatarı konuştur ve Sesimi Dinle
                            Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Expanded(
                                  child: Padding(
                                    padding: const EdgeInsets.symmetric(horizontal: 6),
                                    child: ElevatedButton.icon(
                                      onPressed: _busy ? null : () async { await _avatarSpeak(cardText); },
                                      icon: const Icon(Icons.record_voice_over, color: Color(0xFFB1215B)),
                                      label: const Text('Avatarı konuştur'),
                                    ),
                                  ),
                                ),
                                Expanded(
                                  child: Padding(
                                    padding: const EdgeInsets.symmetric(horizontal: 6),
                                    child: ElevatedButton.icon(
                                      onPressed: _busy || _recordedAudioBytes == null ? null : () async { await _playRecordedAudio(); },
                                      icon: const Icon(Icons.play_circle_outline, color: Color(0xFFB1215B)),
                                      label: const Text('Sesimi Dinle'),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                        const SizedBox(height: 14),
                        Container(
                          width: double.infinity,
                          constraints: const BoxConstraints(minHeight: 38, maxHeight: 110),
                          padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 13),
                          decoration: BoxDecoration(
                            color: Color(0xFFFFF7FB),
                            borderRadius: BorderRadius.circular(17),
                          ),
                          child: Text(
                            _isRecording ? 'Kayıt yapılıyor...' : (_transcript.isNotEmpty ? _transcript : (_lastTranscript ?? 'Buraya konuşmanı yazacak veya kayıt yapacaksın')),
                            style: const TextStyle(fontSize: 15.3, color: Color(0xFF8B3A6F), fontStyle: FontStyle.italic),
                          ),
                        ),
                        if (_showScoreTable && _wordScores.isNotEmpty) ...[
                          const SizedBox(height: 16),
                          Container(
                            width: double.infinity,
                            padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
                            decoration: BoxDecoration(
                              gradient: LinearGradient(
                                colors: [
                                  Color(0xFFFECFEF),
                                  Color(0xFFE9DAF8),
                                ],
                                begin: Alignment.topLeft,
                                end: Alignment.bottomRight,
                              ),
                              borderRadius: BorderRadius.circular(20),
                              border: Border.all(color: Color(0xFFD7C7F9), width: 2),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                  children: [
                                    Text(
                                      'Kelime Skorları',
                                      style: TextStyle(
                                        fontSize: 18,
                                        fontWeight: FontWeight.bold,
                                        color: Color(0xFF7A225A),
                                        fontFamily: 'Montserrat',
                                      ),
                                    ),
                                    Container(
                                      padding: EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                                      decoration: BoxDecoration(
                                        color: _scorePercentage >= 80
                                            ? Color(0xFF4CAF50)
                                            : _scorePercentage >= 50
                                                ? Color(0xFFFF9800)
                                                : Color(0xFFF44336),
                                        borderRadius: BorderRadius.circular(12),
                                      ),
                                      child: Text(
                                        '${_scorePercentage.toStringAsFixed(1)}%',
                                        style: TextStyle(
                                          fontSize: 16,
                                          fontWeight: FontWeight.bold,
                                          color: Colors.white,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                                SizedBox(height: 8),
                                Text(
                                  'Toplam Puan: $_totalScore / ${WordScorer.calculateMaxScore(_wordScores)}',
                                  style: TextStyle(
                                    fontSize: 14,
                                    color: Color(0xFF8B3A6F),
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                SizedBox(height: 12),
                                Container(
                                  constraints: BoxConstraints(
                                    maxHeight: MediaQuery.of(context).size.height * 0.35,
                                  ),
                                  child: ListView.builder(
                                    shrinkWrap: true,
                                    physics: const AlwaysScrollableScrollPhysics(),
                                    itemCount: _wordScores.length,
                                    itemBuilder: (context, index) {
                                      final score = _wordScores[index];
                                      return Container(
                                        margin: EdgeInsets.only(bottom: 8),
                                        padding: EdgeInsets.all(12),
                                        decoration: BoxDecoration(
                                          color: score.isCorrect
                                              ? Color(0xFFE8F5E9)
                                              : Color(0xFFFFEBEE),
                                          borderRadius: BorderRadius.circular(12),
                                          border: Border.all(
                                            color: score.isCorrect
                                                ? Color(0xFF4CAF50)
                                                : Color(0xFFF44336),
                                            width: 1.5,
                                          ),
                                        ),
                                        child: Row(
                                          children: [
                                            Expanded(
                                              flex: 2,
                                              child: Column(
                                                crossAxisAlignment: CrossAxisAlignment.start,
                                                children: [
                                                  Text(
                                                    'Söylenen:',
                                                    style: TextStyle(
                                                      fontSize: 11,
                                                      color: Color(0xFF8B3A6F),
                                                      fontWeight: FontWeight.w600,
                                                    ),
                                                  ),
                                                  SizedBox(height: 4),
                                                  Text(
                                                    score.word,
                                                    style: TextStyle(
                                                      fontSize: 14,
                                                      fontWeight: FontWeight.bold,
                                                      color: Color(0xFF7A225A),
                                                    ),
                                                  ),
                                                ],
                                              ),
                                            ),
                                            Expanded(
                                              flex: 2,
                                              child: Column(
                                                crossAxisAlignment: CrossAxisAlignment.start,
                                                children: [
                                                  Text(
                                                    'Doğrusu:',
                                                    style: TextStyle(
                                                      fontSize: 11,
                                                      color: Color(0xFF8B3A6F),
                                                      fontWeight: FontWeight.w600,
                                                    ),
                                                  ),
                                                  SizedBox(height: 4),
                                                  Text(
                                                    score.correctWord,
                                                    style: TextStyle(
                                                      fontSize: 14,
                                                      fontWeight: FontWeight.bold,
                                                      color: Color(0xFF7A225A),
                                                    ),
                                                  ),
                                                ],
                                              ),
                                            ),
                                            Container(
                                              width: 60,
                                              alignment: Alignment.center,
                                              padding: EdgeInsets.symmetric(vertical: 8, horizontal: 12),
                                              decoration: BoxDecoration(
                                                color: score.isCorrect
                                                    ? Color(0xFF4CAF50)
                                                    : score.score > 0
                                                        ? Color(0xFFFF9800)
                                                        : Color(0xFFF44336),
                                                borderRadius: BorderRadius.circular(8),
                                              ),
                                              child: Text(
                                                '${score.score}',
                                                style: TextStyle(
                                                  fontSize: 16,
                                                  fontWeight: FontWeight.bold,
                                                  color: Colors.white,
                                                ),
                                              ),
                                            ),
                                          ],
                                        ),
                                      );
                                    },
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}


