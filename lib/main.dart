import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:speech_to_text/speech_recognition_result.dart';
import 'package:speech_to_text/speech_to_text.dart';

void main() {
  runApp(const TCLControlProApp());
}

class TCLControlProApp extends StatelessWidget {
  const TCLControlProApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'TCL Control Pro',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        brightness: Brightness.dark,
        primaryColor: const Color(0xFF222846),
        scaffoldBackgroundColor: const Color(0xFF181626),
        useMaterial3: true,
      ),
      home: const ControlScreen(),
    );
  }
}

class ControlScreen extends StatefulWidget {
  const ControlScreen({super.key});

  @override
  State<ControlScreen> createState() => _ControlScreenState();
}

class _ControlScreenState extends State<ControlScreen> {
  final SpeechToText _speechToText = SpeechToText();
  bool _speechEnabled = false;
  String _lastWords = '';
  String _ipUrl = 'http://192.168.1.100:8080/sony';
  final TextEditingController _ipController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _initSpeech();
    _ipController.text = _ipUrl;
  }

  void _initSpeech() async {
    _speechEnabled = await _speechToText.initialize(
      onError: (val) => print('Erro de voz: $val'),
      onStatus: (val) => print('Status de voz: $val'),
    );
    if (mounted) setState(() {});
  }

  void _startListening() async {
    await _speechToText.listen(
      onResult: _onSpeechResult,
      localeId: 'pt_BR',
    );
  }

  void _stopListening() async {
    await _speechToText.stop();
  }

  void _onSpeechResult(SpeechRecognitionResult result) {
    setState(() {
      _lastWords = result.recognizedWords;
    });
    _interpretarComandoDeVoz(_lastWords.toLowerCase());
  }

  Future<void> _sendTvCommand(String action, String parameter) async {
    try {
      final response = await http.post(
        Uri.parse(_ipUrl),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'method': action,
          'version': '1.0',
          'id': 1,
          'params': [parameter],
        }),
      ).timeout(const Duration(seconds: 3));

      if (response.statusCode != 200) {
        print('Erro na resposta da TV: ${response.statusCode}');
      }
    } catch (e) {
      print('Erro ao enviar comando: $e');
    }
  }

  void _interpretarComandoDeVoz(String comando) {
    if (comando.contains('ligar') || comando.contains('iniciar')) {
      _sendTvCommand('setPowerStatus', 'true');
    } else if (comando.contains('desligar') || comando.contains('parar')) {
      _sendTvCommand('setPowerStatus', 'false');
    } else if (comando.contains('volume')) {
      if (comando.contains('aumentar') || comando.contains('mais')) {
        _sendTvCommand('volumeUp', '');
      } else if (comando.contains('diminuir') || comando.contains('menos')) {
        _sendTvCommand('volumeDown', '');
      }
    } else if (comando.contains('mudo')) {
      _sendTvCommand('setMute', 'true');
    } else if (comando.contains('home') || comando.contains('início')) {
      _sendTvCommand('sendIRCC', 'AAAAAQAAAAEAAABgAw=='); // Exemplo de IRCC Home
    }
  }

  void _showConfigDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Configurar IP da TV'),
        content: TextField(
          controller: _ipController,
          decoration: const InputDecoration(labelText: 'URL da API (IP:Porta)'),
          keyboardType: TextInputType.url,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancelar'),
          ),
          ElevatedButton(
            onPressed: () {
              setState(() {
                _ipUrl = _ipController.text.trim();
              });
              Navigator.pop(context);
            },
            child: const Text('Salvar'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('TCL Control Pro'),
        actions: [
          IconButton(
            icon: const Icon(Icons.settings),
            onPressed: _showConfigDialog,
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(16.0),
            child: Text(
              _speechToText.isListening
                  ? 'Ouvindo...'
                  : _speechEnabled
                      ? 'Toque no microfone para comandar por voz'
                      : 'Reconhecimento de voz indisponível',
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 16, color: Colors.blueAccent),
            ),
          ),
          Expanded(
            child: GridView.count(
              crossAxisCount: 3,
              padding: const EdgeInsets.all(16.0),
              mainAxisSpacing: 10,
              crossAxisSpacing: 10,
              children: [
                _buildButton(Icons.power_settings_new, Colors.red, 'Power', () => _sendTvCommand('setPowerStatus', 'true')),
                _buildButton(Icons.home, Colors.blue, 'Home', () => _sendTvCommand('sendIRCC', 'AAAAAQAAAAEAAABgAw==')),
                _buildButton(Icons.keyboard_arrow_up, Colors.white, 'Cima', () => _sendTvCommand('sendIRCC', 'AAAAAQAAAAEAAAB0Aw==')),
                _buildButton(Icons.keyboard_arrow_left, Colors.white, 'Esquerda', () => _sendTvCommand('sendIRCC', 'AAAAAQAAAAEAAAA0Aw==')),
                _buildButton(Icons.check_circle_outline, Colors.green, 'OK', () => _sendTvCommand('sendIRCC', 'AAAAAQAAAAEAAABlAw==')),
                _buildButton(Icons.keyboard_arrow_right, Colors.white, 'Direita', () => _sendTvCommand('sendIRCC', 'AAAAAQAAAAEAAAAzAw==')),
                _buildButton(Icons.keyboard_arrow_down, Colors.white, 'Baixo', () => _sendTvCommand('sendIRCC', 'AAAAAQAAAAEAAAB1Aw==')),
                _buildButton(Icons.volume_up, Colors.orange, 'Vol +', () => _sendTvCommand('volumeUp', '')),
                _buildButton(Icons.volume_down, Colors.orange, 'Vol -', () => _sendTvCommand('volumeDown', '')),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(16.0),
            child: Text(
              'Último comando: $_lastWords',
              style: const TextStyle(color: Colors.grey),
            ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: _speechToText.isListening ? _stopListening : _startListening,
        tooltip: 'Comando por Voz',
        backgroundColor: Colors.blueAccent,
        child: Icon(
          _speechToText.isListening ? Icons.mic_off : Icons.mic,
          color: Colors.white,
        ),
      ),
    );
  }

  Widget _buildButton(IconData icon, Color color, String label, VoidCallback onPressed) {
    return InkWell(
      onTap: onPressed,
      child: Container(
        decoration: BoxDecoration(
          color: const Color(0xFF222846),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: color.withOpacity(0.5)),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 36, color: color),
            const SizedBox(height: 5),
            Text(label, style: const TextStyle(color: Colors.white70, fontSize: 12)),
          ],
        ),
      ),
    );
  }
}
