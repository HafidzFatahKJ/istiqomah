import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'package:istiqomah/core/logic.dart';
import 'package:istiqomah/phone.dart';
import 'package:istiqomah/store.dart';

/// HP tiruan untuk tes: simpanan di memori, dan semua panggilan dicatat.
class FakePhone implements Phone {
  final saved = <String, String>{};
  final plans = <Item>[], skips = <Item>[];
  List<dynamic> done = [];
  String answer = 'ok';
  bool full = false;
  int widgets = 0;

  @override
  Future<String?> read(String key) async => saved[key];
  @override
  Future<void> write(String key, String value) async => full ? throw const FileSystemException('penuh') : saved[key] = value;
  @override
  Future<void> remove(String key) async => saved.remove(key);
  @override
  Future<void> schedule(Item plan) async => plans.add(copyOf(plan));
  @override
  Future<void> skip(Item settled) async => skips.add(settled);
  @override
  Future<List<dynamic>> takeDone() async {
    final result = done;
    done = [];
    return result;
  }

  @override
  Future<bool> allowNotifications() async => true;
  @override
  Future<String> verify() async => answer;
  @override
  Future<void> hide(bool on) async {}
  @override
  Future<void> widget(String data) async => widgets++;
  @override
  Future<bool> small() async => false;
  String asked = '';
  @override
  Future<String> page() async => asked;
  Item? file;
  final calls = <String>[];
  @override
  Future<Item?> pickSound() async => file;
  @override
  Future<void> removeSound(String id) async => calls.add('hapus $id');
  @override
  Future<void> play(String id) async => calls.add('putar $id');
  @override
  Future<void> stop() async => calls.add('stop');
  @override
  Future<void> openSettings() async => calls.add('pengaturan');
  bool shares = true; // menu Bagikan dipakai, bukan ditutup
  Uint8List? shared, picked;
  String sharedText = '';
  @override
  Future<bool> shareFile(String name, Uint8List bytes, {String text = ''}) async {
    calls.add('bagikan $name');
    sharedText = text;
    shared = bytes;
    return shares;
  }

  @override
  Future<Uint8List?> pickFile() async => picked;
  late void Function() pressDone;
  late void Function(String event, String url) heard;
  late final place = Directory.systemTemp.createTempSync('istiqomah');
  final compassEvents = StreamController<(double, bool)>.broadcast();
  Object? lost; // galat lokasi
  final buzzes = <int>[];
  @override
  Future<String> folder() async => place.path;
  @override
  Future<void> buzz(int milliseconds) async => buzzes.add(milliseconds);
  @override
  Future<void> recite(String url, String? next) async => calls.add('baca ${url.split('/').last} ${next?.split('/').last}');
  @override
  Future<void> pauseRecite() async => calls.add('jeda');
  @override
  Future<void> resumeRecite() async => calls.add('lanjut');
  @override
  Future<void> stopRecite() async => calls.add('berhenti');
  @override
  Future<(double, double)> locate() async => lost == null ? (-6.91749, 107.61912) : throw lost!;
  @override
  Stream<(double, bool)> compass() => compassEvents.stream;
  bool online = true;
  @override
  Future<bool> listen({required void Function(bool on) network, required void Function() done, required void Function() ended, required void Function(String event, String url) recite}) async {
    heard = recite;
    pressDone = done;
    return online;
  }
}
