import 'package:flutter/material.dart';
import 'package:huff_press/models/huffman_result.dart';
import 'package:huff_press/services/huffman_services.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:huff_press/widgets/tree_painter.dart';
import 'dart:async';
import 'package:file_picker/file_picker.dart';
import 'dart:io';
import 'package:file_saver/file_saver.dart';
import 'dart:typed_data';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  String? originalText;
  Map<String, int>? freqMap;
  HuffmanResult? result;
  Map<String, String>? table;
  String? binaryString;
  late TextEditingController _controller;
  final HuffmanServices _service = HuffmanServices();
  int _currentStep = -1;
  bool _isPlaying = false;
  Timer? _timer;
  String? decompressedText;

  final List<Map<String, String>> _presets = [
    {'label': 'Hello World', 'text': 'Hello World'},
    {'label': 'Quick Fox', 'text': 'The quick brown fox jumps over the lazy dog'},
    {'label': 'Repeated', 'text': 'AAAAABBBBBCCCCDDDEEF'},
  ];

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController();
  }

  @override
  void dispose() {
    super.dispose();
    _controller.dispose();
    _timer?.cancel();
  }

  Widget _buildChartTab() {
    final entries = freqMap!.entries.toList();
    entries.sort((a, b) => b.value.compareTo(a.value));

    final colors = [
      Color(0xFFCBA6F7),
      Color(0xFFA6E3A1),
      Color(0xFF89B4FA),
      Color(0xFFF9E2AF),
      Color(0xFFF38BA8),
      Color(0xFF94E2D5),
      Color(0xFFEBA0AC),
      Color(0xFFB4BEFE),
    ];

    final barGroups = entries.asMap().entries.map((e) {
      final index = e.key;
      final freq = e.value.value;
      return BarChartGroupData(
        x: index,
        barRods: [
          BarChartRodData(
            toY: freq.toDouble(),
            color: colors[index % colors.length],
            width: 30,
            borderRadius: BorderRadius.circular(4),
          ),
        ],
      );
    }).toList();

    return Padding(
      padding: EdgeInsets.only(left: 24, right: 24, top: 24, bottom: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Character Frequency Distribution',
            style: TextStyle(color: Color(0xFFCDD6F4), fontSize: 16, fontWeight: FontWeight.bold),
          ),
          SizedBox(height: 12),
          Expanded(
            child: BarChart(
              BarChartData(
                barTouchData: BarTouchData(enabled: false),
                maxY: entries.first.value.toDouble() + 0.5,
                minY: 0,
                barGroups: barGroups,
                gridData: FlGridData(
                  show: true,
                  horizontalInterval: 1,
                  getDrawingHorizontalLine: (value) => FlLine(color: Color(0xFF313244), strokeWidth: 1),
                  drawVerticalLine: false,
                ),
                borderData: FlBorderData(show: false),
                titlesData: FlTitlesData(
                  show: true,
                  topTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
                  rightTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
                  bottomTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      reservedSize: 50,
                      getTitlesWidget: (value, meta) {
                        final index = value.toInt();
                        if (index >= entries.length) return SizedBox();
                        final char = entries[index].key;
                        return Padding(
                          padding: EdgeInsets.only(top: 8),
                          child: Text(
                            char == ' ' ? '·' : char,
                            style: TextStyle(
                              color: colors[index % colors.length],
                              fontSize: 13,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                  leftTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      reservedSize: 28,
                      interval: 1,
                      getTitlesWidget: (value, meta) {
                        if (value % 1 != 0) return SizedBox();
                        return Text('${value.toInt()}', style: TextStyle(color: Color(0xFF6C7086), fontSize: 12));
                      },
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTreeTab() {
    final leafCount = result!.steps.length + 1;
    return Column(
      children: [
        Expanded(
          child: InteractiveViewer(
            boundaryMargin: EdgeInsets.all(double.infinity),
            minScale: 0.01,
            maxScale: 3.0,
            child: CustomPaint(
              painter: TreePainter(
                root: result!.root,
                currentStep: _currentStep,
                highlightedStep: _currentStep == -1 ? null : result!.steps[_currentStep],
              ),
              size: Size(leafCount * 150, 800),
            ),
          ),
        ),
        Container(
          color: Color(0xFF181825),
          padding: EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          child: Center(
            child: Text(
              'Use Next / Previous to highlight each merge step',
              style: TextStyle(color: Color(0xFF6C7086), fontSize: 12),
            ),
          ),
        ),
        Container(
          color: Color(0xFF181825),
          padding: EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          child: Center(
            child: _currentStep == -1
                ? Text('No step selected', style: TextStyle(color: Color(0xFF6C7086)))
                : Text(
                    'Step: ${_currentStep + 1} / ${result!.steps.length}',
                    style: TextStyle(color: Color(0xFF6C7086)),
                  ),
          ),
        ),
        Container(
          color: Color(0xFF181825),
          padding: EdgeInsets.all(16),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              ElevatedButton(
                onPressed: () {
                  if (_currentStep > 0) {
                    setState(() => _currentStep--);
                  } else if (_currentStep == 0) {
                    setState(() => _currentStep = -1);
                  }
                },
                style: ElevatedButton.styleFrom(backgroundColor: Color(0xFF313244)),
                child: Text('<- Previous', style: TextStyle(color: Color(0xFFCDD6F4))),
              ),
              SizedBox(width: 16),
              ElevatedButton(
                style: ElevatedButton.styleFrom(backgroundColor: Color(0xFFCBA6F7)),
                onPressed: () {
                  if (_isPlaying) {
                    _timer?.cancel();
                    _isPlaying = false;
                    setState(() {});
                  } else {
                    _isPlaying = true;
                    _timer = Timer.periodic(Duration(seconds: 1), (timer) {
                      if (_currentStep < result!.steps.length - 1) {
                        _currentStep++;
                        setState(() {});
                      } else {
                        timer.cancel();
                        _isPlaying = false;
                        setState(() {});
                      }
                    });
                  }
                },
                child: Text(_isPlaying ? 'Stop' : 'Auto Play', style: TextStyle(color: Color(0xFF1E1E2E))),
              ),
              SizedBox(width: 16),
              ElevatedButton(
                style: ElevatedButton.styleFrom(backgroundColor: Color(0xFF313244)),
                onPressed: () {
                  if (_currentStep < result!.steps.length - 1) {
                    setState(() => _currentStep++);
                  }
                },
                child: Text('Next ->', style: TextStyle(color: Color(0xFFCDD6F4))),
              ),
            ],
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Color(0xFF1E1E2E),
      body: Row(
        children: [
          // --- LEFT PANEL ---
          Container(
            width: MediaQuery.of(context).size.width * .35,
            color: Color(0xFF181825),
            child: Column(
              children: [
                // Header
                Padding(
                  padding: EdgeInsets.fromLTRB(10, 16, 10, 8),
                  child: Column(
                    children: [
                      Text(
                        'HuffPress',
                        style: TextStyle(color: Color(0xFFCBA6F7), fontWeight: FontWeight.bold, fontSize: 40),
                      ),
                      Text(
                        'File Compression Visualizer',
                        style: TextStyle(color: Color(0xFF6C7086), fontWeight: FontWeight.w200, fontSize: 18),
                      ),
                    ],
                  ),
                ),

                // Preset chips
                Padding(
                  padding: EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                  child: Row(
                    children: _presets.map((preset) {
                      return Padding(
                        padding: EdgeInsets.only(right: 8),
                        child: ActionChip(
                          label: Text(preset['label']!, style: TextStyle(color: Color(0xFFCBA6F7), fontSize: 11)),
                          backgroundColor: Color(0xFF313244),
                          side: BorderSide(color: Color(0xFF45475A)),
                          onPressed: () {
                            _controller.text = preset['text']!;
                            setState(() {});
                          },
                        ),
                      );
                    }).toList(),
                  ),
                ),

                // Text input
                Expanded(
                  child: Padding(
                    padding: EdgeInsets.fromLTRB(20, 8, 20, 8),
                    child: TextField(
                      controller: _controller,
                      maxLines: null,
                      expands: true,
                      style: TextStyle(color: Color(0xFFCDD6F4)),
                      decoration: InputDecoration(
                        hintText: 'Type or paste text here...',
                        hintStyle: TextStyle(color: Color(0xFF6C7086)),
                        filled: true,
                        fillColor: Color(0xFF313244),
                        contentPadding: EdgeInsets.all(16),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: BorderSide.none,
                        ),
                      ),
                    ),
                  ),
                ),

                // Stat cards
                Padding(
                  padding: EdgeInsets.fromLTRB(20, 8, 20, 8),
                  child: Row(
                    children: [
                      Expanded(
                        child: Container(
                          padding: EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(10),
                            color: Color(0xFF313244),
                            border: Border(left: BorderSide(color: Color(0xFFCBA6F7), width: 3)),
                          ),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Text(
                                originalText == null ? '0' : '${originalText!.length}',
                                style: TextStyle(color: Color(0xFFCDD6F4), fontWeight: FontWeight.bold),
                              ),
                              SizedBox(height: 4),
                              Text('Characters', style: TextStyle(color: Color(0xFF6C7086), fontSize: 11)),
                            ],
                          ),
                        ),
                      ),
                      SizedBox(width: 12),
                      Expanded(
                        child: Container(
                          padding: EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(10),
                            color: Color(0xFF313244),
                            border: Border(left: BorderSide(color: Color(0xFF89B4FA), width: 3)),
                          ),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Text(
                                freqMap == null ? '0' : '${freqMap!.length}',
                                style: TextStyle(color: Color(0xFFCDD6F4), fontWeight: FontWeight.bold),
                              ),
                              SizedBox(height: 4),
                              Text('Unique', style: TextStyle(color: Color(0xFF6C7086), fontSize: 11)),
                            ],
                          ),
                        ),
                      ),
                      SizedBox(width: 12),
                      Expanded(
                        child: Container(
                          padding: EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(10),
                            color: Color(0xFF313244),
                            border: Border(left: BorderSide(color: Color(0xFFA6E3A1), width: 3)),
                          ),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Text(
                                originalText == null ? '0 bits' : '${originalText!.length * 8} bits',
                                style: TextStyle(color: Color(0xFFCDD6F4), fontWeight: FontWeight.bold),
                              ),
                              SizedBox(height: 4),
                              Text('Original Size', style: TextStyle(color: Color(0xFF6C7086), fontSize: 11)),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),

                // Import button
                Padding(
                  padding: EdgeInsets.fromLTRB(20, 0, 20, 8),
                  child: OutlinedButton(
                    style: OutlinedButton.styleFrom(
                      foregroundColor: Color(0xFFCBA6F7),
                      side: BorderSide(color: Color(0xFFCBA6F7)),
                      minimumSize: Size(double.infinity, 50),
                    ),
                    onPressed: () async {
                      final picker = await FilePicker.platform.pickFiles(
                        type: FileType.custom,
                        allowedExtensions: ['txt'],
                      );
                      if (picker == null) return;
                      final file = picker.files.single;
                      if (file.size > 100000) {
                        ScaffoldMessenger.of(
                          context,
                        ).showSnackBar(SnackBar(content: Text('File too large — please use a file under 100KB')));
                        return;
                      }
                      final contents = await File(file.path!).readAsString();
                      _controller.text = contents;
                      setState(() {});
                    },
                    child: Text('Import .txt'),
                  ),
                ),

                // Compress button
                Padding(
                  padding: EdgeInsets.fromLTRB(20, 0, 20, 20),
                  child: ElevatedButton(
                    onPressed: () {
                      if (_controller.text.isEmpty) {
                        ScaffoldMessenger.of(
                          context,
                        ).showSnackBar(SnackBar(content: Text('Please enter some text first')));
                        return;
                      }
                      originalText = _controller.text;
                      freqMap = _service.buildFrequencyMap(_controller.text);
                      dynamic queue = _service.buildMinHeap(freqMap!);
                      result = _service.buildHuffmanTree(queue);
                      table = _service.buildCodeTable(result!.root);
                      binaryString = _service.compressString(originalText!, table!);
                      decompressedText = null;
                      _currentStep = -1;
                      setState(() {});
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Color(0xFFCBA6F7),
                      minimumSize: Size(double.infinity, 50),
                    ),
                    child: Text('Compress', style: TextStyle(color: Color(0xFF1E1E2E))),
                  ),
                ),
              ],
            ),
          ),

          // --- RIGHT PANEL ---
          Expanded(
            child: Container(
              color: Color(0xFF1E1E2E),
              child: DefaultTabController(
                length: 4,
                child: Column(
                  children: [
                    TabBar(
                      labelColor: Color(0xFFCBA6F7),
                      unselectedLabelColor: Color(0xFF6C7086),
                      indicatorColor: Color(0xFFCBA6F7),
                      dividerColor: Colors.transparent,
                      tabs: [
                        Tab(text: 'Results'),
                        Tab(text: 'Code Table'),
                        Tab(text: 'Frequency Chart'),
                        Tab(text: 'Tree'),
                      ],
                    ),
                    Expanded(
                      child: TabBarView(
                        children: [
                          // --- RESULTS TAB ---
                          result != null
                              ? SingleChildScrollView(
                                  child: Padding(
                                    padding: const EdgeInsets.all(16.0),
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Row(
                                          crossAxisAlignment: CrossAxisAlignment.start,
                                          children: [
                                            Expanded(
                                              child: Container(
                                                decoration: BoxDecoration(
                                                  color: Color(0xFF313244),
                                                  borderRadius: BorderRadius.circular(12),
                                                ),
                                                padding: EdgeInsets.all(16),
                                                child: Column(
                                                  children: [
                                                    Text(
                                                      '${originalText!.length * 8} bits',
                                                      style: TextStyle(
                                                        fontWeight: FontWeight.w500,
                                                        fontSize: 40,
                                                        color: Color(0xFFCDD6F4),
                                                      ),
                                                    ),
                                                    Text(
                                                      'Original Size',
                                                      style: TextStyle(
                                                        fontWeight: FontWeight.w200,
                                                        fontSize: 20,
                                                        color: Color(0xFFCDD6F4),
                                                      ),
                                                    ),
                                                    Text(
                                                      '${originalText!.length} characters × 8 bits',
                                                      style: TextStyle(
                                                        fontWeight: FontWeight.w200,
                                                        fontSize: 14,
                                                        color: Color(0xFF6C7086),
                                                      ),
                                                    ),
                                                  ],
                                                ),
                                              ),
                                            ),
                                            SizedBox(width: 16),
                                            Expanded(
                                              child: Container(
                                                padding: EdgeInsets.all(16),
                                                decoration: BoxDecoration(
                                                  color: Color(0xFF313244),
                                                  borderRadius: BorderRadius.circular(12),
                                                ),
                                                child: Column(
                                                  children: [
                                                    Text(
                                                      '${binaryString!.length} bits',
                                                      style: TextStyle(
                                                        fontWeight: FontWeight.w500,
                                                        fontSize: 40,
                                                        color: Color(0xFFA6E3A1),
                                                      ),
                                                    ),
                                                    Text(
                                                      'Compressed Size',
                                                      style: TextStyle(
                                                        fontWeight: FontWeight.w200,
                                                        fontSize: 20,
                                                        color: Color(0xFFCDD6F4),
                                                      ),
                                                    ),
                                                  ],
                                                ),
                                              ),
                                            ),
                                          ],
                                        ),
                                        SizedBox(height: 16),
                                        Center(
                                          child: Text(
                                            'Compression Ratio: ${((originalText!.length * 8 - binaryString!.length) / (originalText!.length * 8) * 100).toStringAsFixed(1)}%',
                                            style: TextStyle(
                                              color: Color(0xFFCBA6F7),
                                              fontSize: 18,
                                              fontWeight: FontWeight.bold,
                                            ),
                                          ),
                                        ),
                                        SizedBox(height: 16),
                                        Text(
                                          'Encoded Binary String',
                                          style: TextStyle(color: Color(0xFFCDD6F4), fontWeight: FontWeight.bold),
                                        ),
                                        SizedBox(height: 8),
                                        Container(
                                          width: double.infinity,
                                          padding: EdgeInsets.all(12),
                                          decoration: BoxDecoration(
                                            color: Color(0xFF181825),
                                            borderRadius: BorderRadius.circular(8),
                                          ),
                                          child: SelectableText(
                                            binaryString!,
                                            style: TextStyle(
                                              fontFamily: 'monospace',
                                              color: Color(0xFFF9E2AF),
                                              fontSize: 13,
                                            ),
                                          ),
                                        ),
                                        SizedBox(height: 12),
                                        ElevatedButton(
                                          onPressed: () {
                                            decompressedText = _service.decompressString(binaryString!, result!.root);
                                            setState(() {});
                                          },
                                          style: ElevatedButton.styleFrom(
                                            backgroundColor: Color(0xFFA6E3A1),
                                            minimumSize: Size(double.infinity, 50),
                                          ),
                                          child: Text('Decompress', style: TextStyle(color: Color(0xFF1E1E2E))),
                                        ),
                                        if (decompressedText != null) ...[
                                          SizedBox(height: 12),
                                          Text(
                                            'Decompressed Output',
                                            style: TextStyle(color: Color(0xFFCDD6F4), fontWeight: FontWeight.bold),
                                          ),
                                          SizedBox(height: 8),
                                          Container(
                                            width: double.infinity,
                                            padding: EdgeInsets.all(12),
                                            decoration: BoxDecoration(
                                              color: Color(0xFF181825),
                                              borderRadius: BorderRadius.circular(8),
                                            ),
                                            child: SelectableText(
                                              decompressedText!,
                                              style: TextStyle(
                                                fontFamily: 'monospace',
                                                color: Color(0xFFF9E2AF),
                                                fontSize: 13,
                                              ),
                                            ),
                                          ),
                                        ],
                                        SizedBox(height: 12),
                                        ElevatedButton(
                                          style: ElevatedButton.styleFrom(
                                            backgroundColor: Color(0xFF89B4FA),
                                            foregroundColor: Color(0xFF1E1E2E),
                                            minimumSize: Size(double.infinity, 50),
                                          ),
                                          onPressed: () async {
                                            await FileSaver.instance.saveFile(
                                              name: 'compressed_output',
                                              bytes: Uint8List.fromList(binaryString!.codeUnits),
                                              ext: 'txt',
                                              mimeType: MimeType.text,
                                            );
                                          },
                                          child: Text('Download Compressed'),
                                        ),
                                      ],
                                    ),
                                  ),
                                )
                              : Center(
                                  child: Text(
                                    'Enter text and press Compress to see results',
                                    style: TextStyle(color: Color(0xFF6C7086)),
                                  ),
                                ),

                          // --- CODE TABLE TAB ---
                          result != null
                              ? Builder(
                                  builder: (context) {
                                    final entries = table!.entries.toList();
                                    entries.sort((a, b) => freqMap![b.key]!.compareTo(freqMap![a.key]!));
                                    return Column(
                                      children: [
                                        Container(
                                          padding: EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                                          color: Color(0xFF313244),
                                          child: Row(
                                            children: [
                                              Expanded(
                                                child: Text(
                                                  'Character',
                                                  style: TextStyle(
                                                    fontWeight: FontWeight.bold,
                                                    color: Color(0xFFCBA6F7),
                                                    fontSize: 13,
                                                  ),
                                                ),
                                              ),
                                              Expanded(
                                                child: Text(
                                                  'Frequency',
                                                  style: TextStyle(
                                                    fontWeight: FontWeight.bold,
                                                    color: Color(0xFFCBA6F7),
                                                    fontSize: 13,
                                                  ),
                                                ),
                                              ),
                                              Expanded(
                                                child: Text(
                                                  'Binary Code',
                                                  style: TextStyle(
                                                    fontWeight: FontWeight.bold,
                                                    color: Color(0xFFCBA6F7),
                                                    fontSize: 13,
                                                  ),
                                                ),
                                              ),
                                              Expanded(
                                                child: Text(
                                                  'Code Length',
                                                  style: TextStyle(
                                                    fontWeight: FontWeight.bold,
                                                    color: Color(0xFFCBA6F7),
                                                    fontSize: 13,
                                                  ),
                                                ),
                                              ),
                                              Expanded(
                                                child: Text(
                                                  'Savings',
                                                  style: TextStyle(
                                                    fontWeight: FontWeight.bold,
                                                    color: Color(0xFFCBA6F7),
                                                    fontSize: 13,
                                                  ),
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                        Divider(height: 1, color: Color(0xFF6C7086)),
                                        Expanded(
                                          child: ListView.builder(
                                            itemCount: entries.length,
                                            itemBuilder: (context, index) {
                                              final char = entries[index].key;
                                              final code = entries[index].value;
                                              final freq = freqMap![char]!;
                                              final codeLength = code.length;
                                              final savings = (8 - codeLength) * freq;
                                              final displayChar = char == ' ' ? '[space]' : char;
                                              final isEven = index % 2 == 0;
                                              return Container(
                                                padding: EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                                                color: isEven ? Color(0xFF313244) : Color(0xFF1E1E2E),
                                                child: Row(
                                                  children: [
                                                    Expanded(
                                                      child: Text(
                                                        displayChar,
                                                        style: TextStyle(
                                                          fontFamily: 'monospace',
                                                          fontSize: 14,
                                                          color: Color(0xFFCDD6F4),
                                                        ),
                                                      ),
                                                    ),
                                                    Expanded(
                                                      child: Text(
                                                        '$freq',
                                                        style: TextStyle(fontSize: 14, color: Color(0xFFCDD6F4)),
                                                      ),
                                                    ),
                                                    Expanded(
                                                      child: Text(
                                                        code,
                                                        style: TextStyle(
                                                          fontFamily: 'monospace',
                                                          fontSize: 14,
                                                          color: Color(0xFFF9E2AF),
                                                        ),
                                                      ),
                                                    ),
                                                    Expanded(
                                                      child: Text(
                                                        '$codeLength bits',
                                                        style: TextStyle(fontSize: 14, color: Color(0xFFCDD6F4)),
                                                      ),
                                                    ),
                                                    Expanded(
                                                      child: Text(
                                                        '$savings bits',
                                                        style: TextStyle(
                                                          color: savings > 0 ? Color(0xFFA6E3A1) : Color(0xFFF38BA8),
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
                                    );
                                  },
                                )
                              : Center(
                                  child: Text(
                                    'Enter text and press Compress to see results',
                                    style: TextStyle(color: Color(0xFF6C7086)),
                                  ),
                                ),

                          // --- FREQUENCY CHART TAB ---
                          result != null
                              ? _buildChartTab()
                              : Center(
                                  child: Text(
                                    'Enter text and press Compress to see results',
                                    style: TextStyle(color: Color(0xFF6C7086)),
                                  ),
                                ),

                          // --- TREE TAB ---
                          result != null
                              ? _buildTreeTab()
                              : Center(
                                  child: Text(
                                    'Enter text and press Compress to see results',
                                    style: TextStyle(color: Color(0xFF6C7086)),
                                  ),
                                ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
