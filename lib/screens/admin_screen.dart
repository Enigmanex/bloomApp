import 'package:flutter/material.dart';
import '../data/dao/user_dao.dart';
import '../data/models/user.dart';

class AdminScreen extends StatefulWidget {
  const AdminScreen({super.key});

  @override
  State<AdminScreen> createState() => _AdminScreenState();
}

class _AdminScreenState extends State<AdminScreen> {
  List<User> users = [];

  final TextEditingController nicknameController = TextEditingController();
  final TextEditingController passwordController = TextEditingController();
  final TextEditingController ageController = TextEditingController();
  String gender = 'Male'; // القيمة الافتراضية
  String character = ''; // لإضافة الشخصية الجديدة
  int isNew = 1; // لإضافة isNew

  @override
  void initState() {
    super.initState();
    fetchUsers();
  }

  Future<void> fetchUsers() async {
    final fetched = await UserDao.fetchAll();
    setState(() => users = fetched);
  }

  Future<void> addUser() async {
    if (nicknameController.text.isEmpty ||
        passwordController.text.isEmpty ||
        ageController.text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Please fill all fields")),
      );
      return;
    }

    final newUser = User(
      nickname: nicknameController.text,
      password: passwordController.text,
      gender: gender,
      age: int.parse(ageController.text),
      character: character.isNotEmpty ? character : null,
      isNew: isNew,
    );

    await UserDao.insert(newUser);
    fetchUsers();

    nicknameController.clear();
    passwordController.clear();
    ageController.clear();
    character = '';
    isNew = 1;

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text("User added successfully")),
    );
  }

  Future<void> deleteUser(int? id) async {
    if (id == null) return; // Safety check
    await UserDao.delete(id);
    fetchUsers();

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text("User deleted successfully")),
    );
  }

  void editUser(User user) {
    nicknameController.text = user.nickname;
    passwordController.text = "";
    ageController.text = user.age.toString();
    gender = user.gender;
    character = user.character ?? '';
    isNew = user.isNew ?? 1;

    showDialog(
      context: context,
      builder: (_) => StatefulBuilder(
        builder: (context, setStateDialog) => AlertDialog(
          title: const Text("Edit User"),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: nicknameController,
                decoration: const InputDecoration(labelText: 'Nickname'),
              ),
              TextField(
                controller: passwordController,
                decoration: const InputDecoration(labelText: 'New Password (optional)'),
                obscureText: true,
              ),
              TextField(
                controller: ageController,
                decoration: const InputDecoration(labelText: 'Age'),
                keyboardType: TextInputType.number,
              ),
              DropdownButton<String>(
                value: gender,
                items: const [
                  DropdownMenuItem(value: 'Male', child: Text('Male')),
                  DropdownMenuItem(value: 'Female', child: Text('Female')),
                ],
                onChanged: (v) {
                  if (v != null) {
                    setStateDialog(() => gender = v);
                  }
                },
              ),
              TextField(
                decoration: const InputDecoration(labelText: 'Character (optional)'),
                onChanged: (v) => setStateDialog(() => character = v),
                controller: TextEditingController(text: character),
              ),
              DropdownButton<int>(
                value: isNew,
                items: const [
                  DropdownMenuItem(value: 1, child: Text('New')),
                  DropdownMenuItem(value: 0, child: Text('Existing')),
                ],
                onChanged: (v) {
                  if (v != null) setStateDialog(() => isNew = v);
                },
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () async {
                final updatedUser = user.copyWith(
                  nickname: nicknameController.text,
                  password: passwordController.text.isNotEmpty
                      ? passwordController.text
                      : user.password,
                  age: int.parse(ageController.text),
                  gender: gender,
                  character: character.isNotEmpty ? character : null,
                  isNew: isNew,
                );

                await UserDao.update(updatedUser);
                fetchUsers();
                Navigator.pop(context);

                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text("User updated successfully")),
                );
              },
              child: const Text("Save"),
            ),
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text("Cancel"),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("Admin Panel"),
        backgroundColor: Colors.blue,
      ),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            // ==================== Add User Form ====================
            TextField(
              controller: nicknameController,
              decoration: const InputDecoration(labelText: 'Nickname'),
            ),
            TextField(
              controller: passwordController,
              decoration: const InputDecoration(labelText: 'Password'),
              obscureText: true,
            ),
            TextField(
              controller: ageController,
              decoration: const InputDecoration(labelText: 'Age'),
              keyboardType: TextInputType.number,
            ),
            DropdownButton<String>(
              value: gender,
              items: const [
                DropdownMenuItem(value: 'Male', child: Text('Male')),
                DropdownMenuItem(value: 'Female', child: Text('Female')),
              ],
              onChanged: (v) {
                if (v != null) setState(() => gender = v);
              },
            ),
            TextField(
              decoration: const InputDecoration(labelText: 'Character (optional)'),
              onChanged: (v) => character = v,
            ),
            DropdownButton<int>(
              value: isNew,
              items: const [
                DropdownMenuItem(value: 1, child: Text('New')),
                DropdownMenuItem(value: 0, child: Text('Existing')),
              ],
              onChanged: (v) {
                if (v != null) setState(() => isNew = v);
              },
            ),
            const SizedBox(height: 10),
            ElevatedButton(
              onPressed: addUser,
              child: const Text("Add User"),
            ),

            const Divider(height: 30, thickness: 1),

            // ==================== Users List ====================
            Expanded(
              child: users.isEmpty
                  ? const Center(child: Text("No users found"))
                  : ListView.builder(
                itemCount: users.length,
                itemBuilder: (context, index) {
                  final user = users[index];
                  return Card(
                    margin: const EdgeInsets.only(bottom: 12),
                    child: ListTile(
                      title: Text("${user.nickname} (ID: ${user.id ?? 'N/A'})"),
                      subtitle: Text(
                        "Age: ${user.age}, Gender: ${user.gender}, "
                            "Character: ${user.character ?? 'None'}, isNew: ${user.isNew ?? 1}\n"
                            "Created: ${user.createdAt ?? 'Unknown'}\n"
                            "Password (hashed): ${user.password}",
                      ),
                      trailing: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          IconButton(
                            icon: const Icon(Icons.edit),
                            onPressed: () => editUser(user),
                          ),
                          IconButton(
                            icon: const Icon(Icons.delete),
                            onPressed: () => deleteUser(user.id),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

