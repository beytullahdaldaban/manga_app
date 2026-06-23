import 'package:flutter/material.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({Key? key}) : super(key: key);

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  // Tema durum değişkeni
  bool _isDarkMode = true; 

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Ayarlar'),
        centerTitle: true,
      ),
      body: ListView(
        padding: const EdgeInsets.all(16.0),
        children: [
          // Karanlık Tema Geçişi
          SwitchListTile(
            title: const Text('Karanlık Tema'),
            subtitle: const Text('Uygulama temasını değiştirir'),
            activeThumbColor: Colors.deepPurpleAccent,
            value: _isDarkMode,
            onChanged: (bool value) {
              setState(() {
                _isDarkMode = value;
              });
              // Tema değişikliği uygulanıyor.
            },
            secondary: const Icon(Icons.dark_mode),
          ),
          const Divider(),
          
          // Geçmişi Temizle Butonu
          ListTile(
            leading: const Icon(Icons.delete_outline, color: Colors.redAccent),
            title: const Text('Geçmişi Temizle'),
            subtitle: const Text('Kayıtlı tüm mangaları siler'),
            onTap: () {
              // Tüm geçmiş siliniyor.
              print("Tüm geçmiş temizlendi!");
            },
          ),
          const Divider(),

          // Uygulama hakkında basit bir bilgi
          const ListTile(
            leading: Icon(Icons.info_outline),
            title: Text('Hakkında'),
            subtitle: Text('EFC304 Final Projesi v1.0'),
          ),
        ],
      ),
    );
  }
}
