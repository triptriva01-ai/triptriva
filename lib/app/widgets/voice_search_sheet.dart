import 'dart:async';

import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:speech_to_text/speech_recognition_error.dart';
import 'package:speech_to_text/speech_recognition_result.dart';
import 'package:speech_to_text/speech_to_text.dart';

import '../theme/app_theme.dart';

/// Voice search: a bottom sheet that listens, shows the words as they are
/// heard, and returns what was said (null if nothing, or cancelled).
///
/// Uses the phone's own speech recognition (Google on Android, Siri on
/// iPhone); the phone asks for the microphone the first time.
abstract final class VoiceSearch {
  static final _speech = SpeechToText();

  static Future<String?> listen() async {
    final heard = await Get.bottomSheet<String>(
      const _ListeningSheet(),
      backgroundColor: AppTheme.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
    );
    final text = heard?.trim() ?? '';
    return text.isEmpty ? null : text;
  }
}

class _ListeningSheet extends StatefulWidget {
  const _ListeningSheet();

  @override
  State<_ListeningSheet> createState() => _ListeningSheetState();
}

class _ListeningSheetState extends State<_ListeningSheet> {
  SpeechToText get _speech => VoiceSearch._speech;

  String _words = '';
  String? _problem;
  bool _listening = false;
  bool _done = false;

  @override
  void initState() {
    super.initState();
    _start();
  }

  @override
  void dispose() {
    if (!_done) _speech.cancel();
    super.dispose();
  }

  Future<void> _start() async {
    final ready = await _speech.initialize(
      onError: _onError,
      onStatus: (status) {
        // "done" once the recogniser has finished with this phrase.
        if (status == 'done' && mounted && !_done) _finish();
      },
    );
    if (!mounted) return;
    if (!ready) {
      setState(
        () => _problem =
            'Voice search needs the microphone. Allow it for TripTriva in your phone settings.',
      );
      return;
    }
    setState(() {
      _listening = true;
      _problem = null;
      _words = '';
    });
    await _speech.listen(
      onResult: _onResult,
      listenOptions: SpeechListenOptions(
        partialResults: true,
        listenFor: const Duration(seconds: 20),
        pauseFor: const Duration(seconds: 3),
        listenMode: ListenMode.search,
        cancelOnError: true,
      ),
    );
  }

  void _onResult(SpeechRecognitionResult result) {
    if (!mounted) return;
    setState(() => _words = result.recognizedWords);
    if (result.finalResult) _finish();
  }

  void _onError(SpeechRecognitionError error) {
    if (!mounted || _done) return;
    setState(() {
      _listening = false;
      _problem =
          error.errorMsg.contains('no_match') ||
              error.errorMsg.contains('speech_timeout')
          ? "Didn't catch that. Tap the mic and try again."
          : "Voice search isn't working right now. Please type instead.";
    });
  }

  void _finish() {
    if (_done) return;
    _done = true;
    _speech.stop();
    Get.back(result: _words);
  }

  /// Fixed size: the sheet never grows with what is said.
  static const _sheetHeight = 340.0;

  /// Long phrases show their latest words, so the text fits its box.
  static const _maxShown = 90;

  String get _shownWords => _words.length <= _maxShown
      ? _words
      : '…${_words.substring(_words.length - _maxShown).trimLeft()}';

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: SizedBox(
        height: _sheetHeight,
        width: double.infinity,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 20, 24, 16),
          child: Column(
            children: [
              Text(
                _problem != null
                    ? 'Voice search'
                    : _listening
                    ? 'Listening…'
                    : 'Starting…',
                style: const TextStyle(
                  color: AppTheme.ink,
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 20),
              GestureDetector(
                onTap: _problem != null ? _start : _finish,
                child: Container(
                  width: 84,
                  height: 84,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: _listening && _problem == null
                        ? AppTheme.green
                        : AppTheme.greenTint,
                  ),
                  child: Icon(
                    Icons.mic,
                    size: 40,
                    color: _listening && _problem == null
                        ? AppTheme.white
                        : AppTheme.green,
                  ),
                ),
              ),
              const SizedBox(height: 16),
              // Takes the space left between the mic and the button; the text
              // is cut to fit rather than pushing the sheet taller.
              Expanded(
                child: Center(
                  child: Text(
                    _problem ??
                        (_words.isEmpty
                            ? 'Say a place or what you are looking for,\nlike "houseboat in Alleppey".'
                            : _shownWords),
                    textAlign: TextAlign.center,
                    maxLines: 3,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: _problem != null || _words.isEmpty
                          ? AppTheme.body
                          : AppTheme.ink,
                      fontSize: _words.isEmpty || _problem != null ? 14 : 17,
                      height: 1.35,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 8),
              SizedBox(
                height: 48,
                child: _problem == null && _words.isNotEmpty
                    ? FilledButton(
                        onPressed: _finish,
                        child: const Text('Search'),
                      )
                    : TextButton(
                        onPressed: () {
                          _done = true;
                          _speech.cancel();
                          Get.back();
                        },
                        child: const Text('Cancel'),
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
