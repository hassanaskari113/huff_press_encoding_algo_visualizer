import 'package:collection/collection.dart';
import 'package:characters/characters.dart';
import 'package:huff_press/models/huffman_node.dart';
import 'package:huff_press/models/huffman_result.dart';
import 'package:huff_press/models/merge_steps.dart';

class HuffmanServices {
  Map<String, int> buildFrequencyMap(String str) {
    final Map<String, int> map = {};

    for (var ch in str.characters) {
      map[ch] = (map[ch] ?? 0) + 1;
    }

    return map;
  }

  PriorityQueue<HuffmanNode> buildMinHeap(Map<String, int> map) {
    final queue = PriorityQueue<HuffmanNode>((a, b) => a.frequency.compareTo(b.frequency));

    for (var entry in map.entries) {
      queue.add(HuffmanNode(char: entry.key, frequency: entry.value));
    }

    return queue;
  }

  HuffmanResult buildHuffmanTree(PriorityQueue<HuffmanNode> queue) {
    final List<MergeSteps> steps = [];

    while (queue.length > 1) {
      final first = queue.removeFirst();
      final second = queue.removeFirst();

      final parent = HuffmanNode(frequency: first.frequency + second.frequency, left: first, right: second);

      queue.add(parent);

      steps.add(MergeSteps(left: first, right: second, parent: parent));
    }

    return HuffmanResult(root: queue.first, steps: steps);
  }

  Map<String, String> buildCodeTable(HuffmanNode root) {
    final Map<String, String> map = {};

    if (root.isLeaf) {
      map[root.char!] = '0';
      return map;
    }

    void build(HuffmanNode node, String code) {
      if (node.isLeaf) {
        map[node.char!] = code;
        return;
      }

      if (node.left != null) {
        build(node.left!, code + '0');
      }

      if (node.right != null) {
        build(node.right!, code + '1');
      }
    }

    build(root, '');

    return map;
  }

  String compressString(String str, Map<String, String> map) {
    final buffer = StringBuffer();

    for (var ch in str.characters) {
      buffer.write(map[ch]!);
    }

    return buffer.toString();
  }

  String decompressString(String encoded, HuffmanNode root) {
    if (root.isLeaf) {
      return root.char! * encoded.length;
    }

    final buffer = StringBuffer();
    HuffmanNode pointer = root;

    for (var bit in encoded.characters) {
      if (bit == '0' && pointer.left != null) {
        pointer = pointer.left!;
      } else if (bit == '1' && pointer.right != null) {
        pointer = pointer.right!;
      }

      if (pointer.isLeaf) {
        buffer.write(pointer.char!);
        pointer = root;
      }
    }

    return buffer.toString();
  }
}
