import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';
import 'package:encrypt/encrypt.dart' as enc;
import 'package:pointycastle/export.dart';
import '../constants/app_constants.dart';

/// Handles AES-256 encryption for files and messages
class EncryptionService {
  /// Generate a new AES-256 key
  static Uint8List generateKey() {
    final secureRandom = FortunaRandom();
    final seedSource = Uint8List(32);
    for (int i = 0; i < 32; i++) {
      seedSource[i] = DateTime.now().microsecondsSinceEpoch % 256;
    }
    secureRandom.seed(KeyParameter(seedSource));
    final keyBytes = secureRandom.nextBytes(32);
    return keyBytes;
  }

  /// Generate a random IV
  static Uint8List generateIV() {
    final secureRandom = FortunaRandom();
    final seedSource = Uint8List(32);
    for (int i = 0; i < 32; i++) {
      seedSource[i] = DateTime.now().microsecondsSinceEpoch % 256;
    }
    secureRandom.seed(KeyParameter(seedSource));
    return secureRandom.nextBytes(AppConstants.ivLength);
  }

  /// Encrypt a message string with AES-256-CBC
  static EncryptedPayload encryptMessage(String plaintext, Uint8List keyBytes) {
    final key = enc.Key(keyBytes);
    final iv = enc.IV(generateIV());
    final encrypter = enc.Encrypter(enc.AES(key, mode: enc.AESMode.cbc));
    final encrypted = encrypter.encrypt(plaintext, iv: iv);

    return EncryptedPayload(
      data: encrypted.bytes,
      iv: iv.bytes,
    );
  }

  /// Decrypt a message
  static String decryptMessage(
    Uint8List ciphertext,
    Uint8List ivBytes,
    Uint8List keyBytes,
  ) {
    final key = enc.Key(keyBytes);
    final iv = enc.IV(ivBytes);
    final encrypter = enc.Encrypter(enc.AES(key, mode: enc.AESMode.cbc));
    return encrypter.decrypt(enc.Encrypted(ciphertext), iv: iv);
  }

  /// Encrypt a file in chunks (streaming)
  static Future<EncryptedFileResult> encryptFile(
    String inputPath,
    String outputPath,
    Uint8List keyBytes,
  ) async {
    final iv = generateIV();
    final key = enc.Key(keyBytes);
    final encrypter = enc.Encrypter(enc.AES(key, mode: enc.AESMode.cbc));

    final inputFile = File(inputPath);
    final outputFile = File(outputPath);
    final bytes = await inputFile.readAsBytes();
    final encrypted = encrypter.encryptBytes(bytes, iv: enc.IV(iv));
    await outputFile.writeAsBytes(encrypted.bytes);

    return EncryptedFileResult(
      outputPath: outputPath,
      iv: iv,
      originalSize: bytes.length,
      encryptedSize: encrypted.bytes.length,
    );
  }

  /// Decrypt a file
  static Future<String> decryptFile(
    String inputPath,
    String outputPath,
    Uint8List ivBytes,
    Uint8List keyBytes,
  ) async {
    final key = enc.Key(keyBytes);
    final iv = enc.IV(ivBytes);
    final encrypter = enc.Encrypter(enc.AES(key, mode: enc.AESMode.cbc));

    final inputFile = File(inputPath);
    final bytes = await inputFile.readAsBytes();
    final decrypted = encrypter.decryptBytes(enc.Encrypted(bytes), iv: iv);
    final outputFile = File(outputPath);
    await outputFile.writeAsBytes(decrypted);

    return outputPath;
  }

  /// Generate a session key pair for key exchange (RSA-2048)
  static AsymmetricKeyPair<RSAPublicKey, RSAPrivateKey> generateKeyPair() {
    final secureRandom = FortunaRandom();
    final seedSource = Uint8List(32);
    for (int i = 0; i < 32; i++) {
      seedSource[i] = DateTime.now().microsecondsSinceEpoch % 256;
    }
    secureRandom.seed(KeyParameter(seedSource));

    final keyGen = RSAKeyGenerator()
      ..init(ParametersWithRandom(
        RSAKeyGeneratorParameters(BigInt.parse('65537'), 2048, 64),
        secureRandom,
      ));

    final pair = keyGen.generateKeyPair();
    return AsymmetricKeyPair<RSAPublicKey, RSAPrivateKey>(
      pair.publicKey as RSAPublicKey,
      pair.privateKey as RSAPrivateKey,
    );
  }

  /// Encrypt the AES session key with RSA public key (for key exchange)
  static Uint8List encryptKeyWithRSA(
    Uint8List aesKey,
    RSAPublicKey publicKey,
  ) {
    final cipher = OAEPEncoding(RSAEngine())
      ..init(true, PublicKeyParameter<RSAPublicKey>(publicKey));
    return cipher.process(aesKey);
  }

  /// Decrypt the AES session key with RSA private key
  static Uint8List decryptKeyWithRSA(
    Uint8List encryptedKey,
    RSAPrivateKey privateKey,
  ) {
    final cipher = OAEPEncoding(RSAEngine())
      ..init(false, PrivateKeyParameter<RSAPrivateKey>(privateKey));
    return cipher.process(encryptedKey);
  }
}

class EncryptedPayload {
  final Uint8List data;
  final Uint8List iv;

  EncryptedPayload({required this.data, required this.iv});

  Map<String, dynamic> toJson() => {
        'data': base64Encode(data),
        'iv': base64Encode(iv),
      };

  factory EncryptedPayload.fromJson(Map<String, dynamic> json) =>
      EncryptedPayload(
        data: base64Decode(json['data'] as String),
        iv: base64Decode(json['iv'] as String),
      );
}

class EncryptedFileResult {
  final String outputPath;
  final Uint8List iv;
  final int originalSize;
  final int encryptedSize;

  EncryptedFileResult({
    required this.outputPath,
    required this.iv,
    required this.originalSize,
    required this.encryptedSize,
  });
}
