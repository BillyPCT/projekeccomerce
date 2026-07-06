// import 'package:billy/main.dart';
// import 'package:billy/modeldata.dart';
// import 'package:flutter/material.dart';

// class TodosScreen extends StatelessWidget {
//   const TodosScreen({super.key, required this.todos});

//   final List<Todo> todos;

//   @override
//   Widget build(BuildContext context) {
//     return Scaffold(
//       appBar: AppBar(title: const Text('Todos')
//       ),
//        drawer: Drawer(
//     child:  ListView(
//     // Important: Remove any padding from the ListView.
//     padding: EdgeInsets.zero,
//     children: [
//       const DrawerHeader(
//         decoration: BoxDecoration(color: Colors.blue),
//         child: Text('Drawer Header'),
//       ),
//       ListTile(
//         title: const Text('Item 1'),
//         onTap: () {
//           // Update the state of the app.
//           // ...
//         },
//       ),
//       ListTile(
//         title: const Text('Item 2'),
//         onTap: () {
//           // Update the state of the app.
//           // ...
//         },
//       ),
//     ],
//   ),
//   ),
//       body: ListView.builder(
//         itemCount: todos.length,
//         itemBuilder: (context, index) {
//           return ListTile(
//             title: Text(todos[index].title),
            
//             onTap: () {
//               Navigator.push(
//                 context,
//                 MaterialPageRoute<void>(
//                   builder: (context) => const DetailScreen(),
//                   settings: RouteSettings(arguments: todos[index]),
//                 ),
//               );
//             },
//           );
//         },
//       ),
//     );
//   }
// }