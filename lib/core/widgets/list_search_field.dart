import 'package:flutter/material.dart';

/// Search box above a list, with a button that empties it.
class ListSearchField extends StatefulWidget {
  final String hint;
  final ValueChanged<String> onChanged;
  final EdgeInsets padding;

  const ListSearchField({
    super.key,
    required this.hint,
    required this.onChanged,
    this.padding = const EdgeInsets.fromLTRB(16, 10, 16, 0),
  });

  @override
  State<ListSearchField> createState() => _ListSearchFieldState();
}

class _ListSearchFieldState extends State<ListSearchField> {
  final _controller = TextEditingController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _changed(String value) {
    setState(() {});
    widget.onChanged(value);
  }

  @override
  Widget build(BuildContext context) => Padding(
    padding: widget.padding,
    child: TextField(
      controller: _controller,
      onChanged: _changed,
      decoration: InputDecoration(
        hintText: widget.hint,
        prefixIcon: const Icon(Icons.search, size: 20),
        suffixIcon: _controller.text.isEmpty
            ? null
            : IconButton(
                tooltip: 'Clear search',
                icon: const Icon(Icons.close, size: 18),
                onPressed: () {
                  _controller.clear();
                  _changed('');
                },
              ),
        isDense: true,
      ),
    ),
  );
}

/// Whether any of [texts] contains what was typed, ignoring capitals and a
/// leading `#` (people paste order numbers with it). Matches everything while
/// nothing is typed.
bool matchesSearch(String query, Iterable<String?> texts) {
  final needle = query.trim().toLowerCase().replaceFirst('#', '');
  return texts.any((text) => (text ?? '').toLowerCase().contains(needle));
}

/// The end of an order's id, which is the part the app shows as its number
/// (six characters, or eight on support tickets). Searching the whole id
/// would match short words by chance.
String orderNumber(String id) =>
    id.length > 8 ? id.substring(id.length - 8) : id;
