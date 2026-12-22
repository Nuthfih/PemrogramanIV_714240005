import 'dart:io';

import 'package:dio_contact/model/contact_model.dart';
import 'package:dio_contact/services/api_services.dart';
import 'package:dio_contact/services/auth_manager.dart';
import 'package:dio_contact/view/screen/login_page.dart';
import 'package:dio_contact/view/screen/qr_scanner_page.dart';
import 'package:dio_contact/view/widget/contact_card.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  final _formKey = GlobalKey<FormState>();
  final _nameCtl = TextEditingController();
  final _numberCtl = TextEditingController();
  String _result = '-';
  final ApiServices _dataService = ApiServices();
  final List<ContactsModel> _contactMdl = [];
  ContactResponse? ctRes;
  bool isEdit = false;
  String idContact = '';

  late SharedPreferences logindata;
  String username = '';
  XFile? _fotoProfil;

  @override
  void initState() {
    super.initState();
    initial();
  }

  void initial() async {
    logindata = await SharedPreferences.getInstance();
    final String? pathFoto = logindata.getString('fotoProfil');
    if (!mounted) return;
    setState(() {
      username = logindata.getString('username') ?? '';
      if (pathFoto != null && File(pathFoto).existsSync()) {
        _fotoProfil = XFile(pathFoto);
      }
    });
  }

  String? _validateName(String? value) {
    if (value != null && value.length < 4) {
      return 'Masukkan minimal 4 karakter';
    }
    return null;
  }

  String? _validatePhoneNumber(String? value) {
    if (value == null || !RegExp(r'^[0-9]+$').hasMatch(value)) {
      return 'Nomor HP harus berisi angka';
    }
    return null;
  }

  Future<void> refreshContactList() async {
    final users = await _dataService.getAllContact();
    if (users == null && await _sesiHabis()) return;
    if (!mounted) return;
    setState(() {
      if (_contactMdl.isNotEmpty) _contactMdl.clear();
      if (users != null) {
        _contactMdl.addAll(users.toList().reversed);
      }
    });
  }

  @override
  void dispose() {
    _nameCtl.dispose();
    _numberCtl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Contacts API'),
        actions: [
          IconButton(
            onPressed: _bukaScanner,
            icon: const Icon(Icons.qr_code_scanner),
          ),
          IconButton(
            onPressed: () {
              _showLogoutConfirmationDialog(context);
            },
            icon: const Icon(Icons.logout),
          ),
        ],
      ),
      body: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(8.0),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Card(
                elevation: 4,
                margin: const EdgeInsets.symmetric(vertical: 2.0),
                color: Colors.tealAccent,
                child: Padding(
                  padding: const EdgeInsets.all(10.0),
                  child: Row(
                    children: [
                      GestureDetector(
                        onTap: _ambilFoto,
                        child: CircleAvatar(
                          radius: 24,
                          backgroundColor: Colors.white,
                          backgroundImage: _fotoProfil == null
                              ? null
                              : FileImage(File(_fotoProfil!.path)),
                          child: _fotoProfil == null
                              ? const Icon(Icons.camera_alt)
                              : null,
                        ),
                      ),
                      const SizedBox(width: 8.0),
                      Text(
                        'Login sebagai : $username',
                        style: const TextStyle(fontWeight: FontWeight.bold),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 20.0),
              TextFormField(
                controller: _nameCtl,
                validator: _validateName,
                decoration: InputDecoration(
                  border: const OutlineInputBorder(),
                  labelText: 'Nama',
                  suffixIcon: IconButton(
                    onPressed: _nameCtl.clear,
                    icon: const Icon(Icons.clear),
                  ),
                ),
              ),
              const SizedBox(height: 8.0),
              TextFormField(
                controller: _numberCtl,
                validator: _validatePhoneNumber,
                keyboardType: TextInputType.number,
                decoration: InputDecoration(
                  border: const OutlineInputBorder(),
                  labelText: 'Nomor HP',
                  suffixIcon: IconButton(
                    onPressed: _numberCtl.clear,
                    icon: const Icon(Icons.clear),
                  ),
                ),
              ),
              const SizedBox(height: 8.0),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Wrap(
                    alignment: WrapAlignment.center,
                    spacing: 8.0,
                    children: [
                      ElevatedButton(
                        onPressed: () async {
                          final isValidForm = _formKey.currentState!.validate();
                          if (_nameCtl.text.isEmpty ||
                              _numberCtl.text.isEmpty) {
                            displaySnackbar('Semua field harus diisi');
                            return;
                          } else if (!isValidForm) {
                            displaySnackbar('Isi form dengan benar');
                            return;
                          }

                          final postModel = ContactInput(
                            namaKontak: _nameCtl.text,
                            nomorHp: _numberCtl.text,
                          );

                          ContactResponse? res;
                          if (isEdit) {
                            res = await _dataService.putContact(
                              idContact,
                              postModel,
                            );
                          } else {
                            res = await _dataService.postContact(postModel);
                          }

                          if (!mounted) return;

                          if (res == null) {
                            if (await _sesiHabis()) return;
                            displaySnackbar(
                              'Gagal menyimpan data. Jika UPDATE, pastikan ada data yang diubah.',
                            );
                            return;
                          }

                          setState(() {
                            ctRes = res;
                            isEdit = false;
                          });
                          _nameCtl.clear();
                          _numberCtl.clear();
                          await refreshContactList();
                        },
                        child: Text(isEdit ? 'UPDATE' : 'POST'),
                      ),
                      if (isEdit)
                        ElevatedButton(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.red,
                          ),
                          onPressed: () {
                            _nameCtl.clear();
                            _numberCtl.clear();
                            setState(() {
                              isEdit = false;
                            });
                          },
                          child: const Text('Cancel Update'),
                        ),
                    ],
                  ),
                ],
              ),
              hasilCard(context),
              Row(
                children: [
                  Expanded(
                    child: ElevatedButton(
                      onPressed: () async {
                        await refreshContactList();
                        setState(() {});
                      },
                      child: const Text('Refresh Data'),
                    ),
                  ),
                  const SizedBox(width: 8.0),
                  ElevatedButton(
                    onPressed: () {
                      setState(() {
                        _result = '-';
                        _contactMdl.clear();
                        ctRes = null;
                      });
                    },
                    child: const Text('Reset'),
                  ),
                ],
              ),
              const SizedBox(height: 8.0),
              const Text(
                'List Contact',
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 20.0,
                ),
              ),
              const SizedBox(height: 8.0),
              Expanded(
                child:
                    _contactMdl.isEmpty ? Text(_result) : _buildListContact(),
              ),
              const SizedBox(height: 20),
            ],
          ),
        ),
      ),
    );
  }

  Widget hasilCard(BuildContext context) {
    return Column(
      children: [
        if (ctRes != null)
          ContactCard(
            ctRes: ctRes!,
            onDismissed: () {
              setState(() {
                ctRes = null;
              });
            },
          )
        else
          const Text(''),
      ],
    );
  }

  void _showDeleteConfirmationDialog(String id, String nama) {
    showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: const Text('Konfirmasi Hapus'),
          content: Text('Apakah Anda yakin ingin menghapus data $nama ?'),
          actions: <Widget>[
            TextButton(
              onPressed: () {
                Navigator.of(context).pop();
              },
              child: const Text('CANCEL'),
            ),
            TextButton(
              onPressed: () async {
                Navigator.of(context).pop();
                ContactResponse? res = await _dataService.deleteContact(id);
                if (!mounted) return;
                if (res == null && await _sesiHabis()) return;
                setState(() {
                  ctRes = res;
                });
                await refreshContactList();
              },
              child: const Text('DELETE'),
            ),
          ],
        );
      },
    );
  }

  void _showSaveQrConfirmationDialog(String nama, String nomor) {
    showDialog(
      context: context,
      builder: (BuildContext dialogContext) {
        return AlertDialog(
          title: const Text('Konfirmasi Simpan'),
          content: Text('Simpan kontak $nama ($nomor)?'),
          actions: <Widget>[
            TextButton(
              onPressed: () {
                Navigator.of(dialogContext).pop();
                setState(() {
                  _nameCtl.text = nama;
                  _numberCtl.text = nomor;
                  isEdit = false;
                });
                displaySnackbar('Data dari QR berhasil dimasukkan ke form');
              },
              child: const Text('BATAL'),
            ),
            TextButton(
              onPressed: () async {
                Navigator.of(dialogContext).pop();
                final postModel = ContactInput(
                  namaKontak: nama,
                  nomorHp: nomor,
                );
                ContactResponse? res = await _dataService.postContact(
                  postModel,
                );
                if (!mounted) return;
                if (res == null) {
                  if (await _sesiHabis()) return;
                  displaySnackbar('Gagal menyimpan kontak dari QR.');
                  return;
                }
                setState(() {
                  ctRes = res;
                  isEdit = false;
                });
                await refreshContactList();
              },
              child: const Text('SIMPAN'),
            ),
          ],
        );
      },
    );
  }

  void _showLogoutConfirmationDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (BuildContext dialogContext) {
        return AlertDialog(
          title: const Text('Konfirmasi Logout'),
          content: const Text('Anda yakin ingin logout?'),
          actions: <Widget>[
            TextButton(
              onPressed: () {
                Navigator.of(dialogContext).pop();
              },
              child: const Text('Tidak'),
            ),
            TextButton(
              onPressed: () async {
                await AuthManager.logout();
                if (!dialogContext.mounted) return;
                Navigator.pushAndRemoveUntil(
                  dialogContext,
                  MaterialPageRoute(builder: (context) => const LoginPage()),
                  (Route<dynamic> route) => false,
                );
              },
              child: const Text('Ya'),
            ),
          ],
        );
      },
    );
  }

  Widget _buildListContact() {
    return ListView.separated(
      itemBuilder: (context, index) {
        final ctList = _contactMdl[index];
        return Card(
          child: ListTile(
            title: Text(ctList.namaKontak),
            subtitle: Text(ctList.nomorHp),
            trailing: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                IconButton(
                  onPressed: () async {
                    final contacts = await _dataService.getSingleContact(
                      ctList.id,
                    );
                    if (!mounted) return;
                    setState(() {
                      if (contacts != null) {
                        _nameCtl.text = contacts.namaKontak;
                        _numberCtl.text = contacts.nomorHp;
                        isEdit = true;
                        idContact = contacts.id;
                      }
                    });
                  },
                  icon: const Icon(Icons.edit),
                ),
                IconButton(
                  onPressed: () {
                    _showDeleteConfirmationDialog(
                      ctList.id,
                      ctList.namaKontak,
                    );
                  },
                  icon: const Icon(Icons.delete),
                ),
              ],
            ),
          ),
        );
      },
      separatorBuilder: (context, index) => const SizedBox(height: 10.0),
      itemCount: _contactMdl.length,
    );
  }

  Future<bool> _sesiHabis() async {
    if (await AuthManager.isLoggedIn()) return false;
    if (!mounted) return true;
    displaySnackbar('Sesi habis, silakan login kembali');
    Navigator.pushAndRemoveUntil(
      context,
      MaterialPageRoute(builder: (context) => const LoginPage()),
      (route) => false,
    );
    return true;
  }

  Future<void> _ambilFoto() async {
    try {
      final XFile? foto = await ImagePicker().pickImage(
        source: ImageSource.camera,
        maxWidth: 600,
      );
      if (foto == null) return;

      final dir = await getApplicationDocumentsDirectory();
      final File simpan =
          await File(foto.path).copy('${dir.path}/foto_profil.jpg');

      await logindata.setString('fotoProfil', simpan.path);
      await FileImage(simpan).evict();

      if (!mounted) return;
      setState(() {
        _fotoProfil = XFile(simpan.path);
      });
    } on PlatformException catch (e) {
      if (!mounted) return;
      displaySnackbar('Tidak dapat membuka kamera: ${e.code}');
    }
  }

  Future<void> _bukaScanner() async {
    final String? hasil = await Navigator.push<String>(
      context,
      MaterialPageRoute(builder: (context) => const QrScannerPage()),
    );
    if (hasil == null || !mounted) return;

    final bagian = hasil.split(';');
    if (bagian.length != 2) {
      displaySnackbar('Format QR tidak dikenali: $hasil');
      return;
    }

    final nama = bagian[0].trim();
    final nomor = bagian[1].trim();
    _showSaveQrConfirmationDialog(nama, nomor);
  }

  dynamic displaySnackbar(String msg) {
    return ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(msg)));
  }
}
