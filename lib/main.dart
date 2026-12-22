import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'data.dart';
import 'model.dart';

void main() => runApp(
  ChangeNotifierProvider(
    create: (_) => MixMatchViewModel(RecipeRepository()),
    child: const MaterialApp(home: Catalog()),
  ),
);

class Catalog extends StatefulWidget {
  const Catalog({super.key});
  @override
  State<Catalog> createState() => _CatalogState();
}

class _CatalogState extends State<Catalog> {
  late Future<List<Recipe>> loading = context.read<MixMatchViewModel>().load();
  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('MixMatch')),
    body: FutureBuilder(
      future: loading,
      builder: (context, s) {
        if (s.hasError)
          return Center(
            child: TextButton(
              onPressed: () => setState(
                () => loading = context.read<MixMatchViewModel>().load(),
              ),
              child: const Text('다시 시도'),
            ),
          );
        if (!s.hasData) return const Center(child: CircularProgressIndicator());
        final vm = context.watch<MixMatchViewModel>();
        return ListView(
          children: [
            for (final r in s.requireData)
              ListTile(
                leading: Image.asset(r.art),
                title: Text(r.name),
                subtitle: Text(r.tag),
                trailing: IconButton(
                  icon: Icon(
                    vm.favorites.contains(r.id)
                        ? Icons.favorite
                        : Icons.favorite_outline,
                  ),
                  onPressed: vm.saving ? null : () => vm.toggle(r.id),
                ),
              ),
          ],
        );
      },
    ),
  );
}
