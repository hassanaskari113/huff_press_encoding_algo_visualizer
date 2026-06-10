import 'package:huff_press/models/huffman_node.dart';
import 'package:huff_press/models/merge_steps.dart';

class HuffmanResult {
  HuffmanResult({required this.root, required this.steps});
  HuffmanNode root;
  List<MergeSteps> steps;
}
