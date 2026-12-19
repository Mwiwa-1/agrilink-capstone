import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:http_parser/http_parser.dart';
import 'token_storage.dart';

/// An error with a message that is safe to show to the user.
class ApiError implements Exception {
  final String message;
  ApiError(this.message);

  @override
  String toString() => message;
}

class ApiService {
  // Debug (flutter run over USB) uses the bridge.
  // Release (the APK for friends) uses the ngrok link.
  static const String _usbUrl = 'http://127.0.0.1:8000';
  static const String _ngrokUrl =
      'https://unleveled-remake-safehouse.ngrok-free.dev';

  static const String baseUrl = kReleaseMode ? _ngrokUrl : _usbUrl;

  static const Map<String, String> _ngrok = {
    'ngrok-skip-browser-warning': 'true',
  };

  static String imageUrl(String path) => '$baseUrl$path';

  /// Turns any error from a list call into a plain message for the screen.
  static String friendlyError(Object e) {
    if (e is ApiError) return e.message;
    if (e is TimeoutException) {
      return 'The server is taking too long. Try again.';
    }
    return "Can't reach the server. Check your connection.";
  }

  /// Success: the login map (access_token and user).
  /// Failure: {'error': 'message'} saying why.
  static Future<Map<String, dynamic>> login(
      String email, String password) async {
    try {
      final response = await http
          .post(
            Uri.parse('$baseUrl/auth/login'),
            headers: {
              'Content-Type': 'application/json',
              ..._ngrok,
            },
            body: jsonEncode({'email': email, 'password': password}),
          )
          .timeout(const Duration(seconds: 10));
      if (response.statusCode == 200) {
        return jsonDecode(response.body) as Map<String, dynamic>;
      }
      if (response.statusCode == 400 || response.statusCode == 401) {
        return {'error': 'Wrong email or password.'};
      }
      if (response.statusCode == 403) {
        return {'error': 'This account is suspended. Contact the admin.'};
      }
      if (response.statusCode == 422) {
        return {'error': 'Please enter a valid email and password.'};
      }
      return {'error': 'Server problem (${response.statusCode}). Try again.'};
    } catch (e) {
      return {'error': "Can't reach the server. Check your connection."};
    }
  }

  /// Returns null on success, or an error message.
  static Future<String?> register(Map<String, dynamic> data) async {
    try {
      final response = await http
          .post(
            Uri.parse('$baseUrl/auth/register'),
            headers: {
              'Content-Type': 'application/json',
              ..._ngrok,
            },
            body: jsonEncode(data),
          )
          .timeout(const Duration(seconds: 10));
      if (response.statusCode == 201) return null;
      return _errorMessage(response);
    } catch (e) {
      return "Can't reach the server.";
    }
  }

  static Future<Map<String, String>> _headers() async {
    final token = await TokenStorage.getToken();
    return {
      'Content-Type': 'application/json',
      'Authorization': 'Bearer $token',
      ..._ngrok,
    };
  }

  static String _errorMessage(http.Response r) {
    try {
      final detail = jsonDecode(r.body)['detail'];
      if (detail is String) return detail;
      if (detail is List && detail.isNotEmpty) {
        return detail.first['msg'].toString();
      }
    } catch (_) {}
    return 'Server error ${r.statusCode}';
  }

  /// Gets a list. On failure it throws an ApiError with a plain message
  /// (or a timeout / connection error that friendlyError understands).
  static Future<List<dynamic>> _getList(String path) async {
    final response = await http
        .get(Uri.parse('$baseUrl$path'), headers: await _headers())
        .timeout(const Duration(seconds: 10));
    if (response.statusCode == 200) {
      return jsonDecode(response.body);
    }
    if (response.statusCode == 401) {
      throw ApiError('Your session expired. Please log in again.');
    }
    if (response.statusCode == 403) {
      throw ApiError("You don't have access to this.");
    }
    if (response.statusCode >= 500) {
      throw ApiError('Server problem (${response.statusCode}). Try again.');
    }
    throw ApiError(_errorMessage(response));
  }

  static Future<List<dynamic>> getListings() => _getList('/listings');

  static Future<List<dynamic>> getMyListings() => _getList('/listings/mine');

  static Future<List<dynamic>> getProducts() => _getList('/products');

  static Future<List<dynamic>> getAdvisory() => _getList('/advisory');

/// Success: the listing map. Failure: {'error': 'message'}.
  static Future<Map<String, dynamic>> getListing(int listingId) async {
    try {
      final response = await http
          .get(
            Uri.parse('$baseUrl/listings/$listingId'),
            headers: await _headers(),
          )
          .timeout(const Duration(seconds: 10));
      if (response.statusCode == 200) {
        return jsonDecode(response.body) as Map<String, dynamic>;
      }
      return {'error': _errorMessage(response)};
    } catch (e) {
      return {'error': "Can't reach the server."};
    }
  }

// ---------- Admin ----------

  static Future<List<dynamic>> getAllUsers() => _getList('/admin/users');

  /// Returns null on success, or an error message.
  static Future<String?> setUserActive(int userId, bool active) async {
    try {
      final response = await http
          .put(
            Uri.parse(
                '$baseUrl/admin/users/$userId/${active ? 'activate' : 'suspend'}'),
            headers: await _headers(),
          )
          .timeout(const Duration(seconds: 10));
      if (response.statusCode == 200) return null;
      return _errorMessage(response);
    } catch (e) {
      return "Can't reach the server.";
    }
  }

  /// Returns null on success, or an error message.
  static Future<String?> updateAdvisory(
    int id, String title, String category, String body) async {
  try {
    final response = await http
        .put(
          Uri.parse('$baseUrl/advisory/$id'),
          headers: await _headers(),
          body: jsonEncode(
              {'title': title, 'category': category, 'body': body}),
        )
        .timeout(const Duration(seconds: 10));
    if (response.statusCode == 200) return null;
    return _errorMessage(response);
  } catch (e) {
    return "Can't reach the server.";
  }
}

  static Future<String?> createAdvisory(
      String title, String category, String body) async {
    try {
      final response = await http
          .post(
            Uri.parse('$baseUrl/advisory'),
            headers: await _headers(),
            body: jsonEncode(
                {'title': title, 'category': category, 'body': body}),
          )
          .timeout(const Duration(seconds: 10));
      if (response.statusCode == 201) return null;
      return _errorMessage(response);
    } catch (e) {
      return "Can't reach the server.";
    }
  }
// ---------- Products (admin) ----------

  /// Returns null on success, or an error message.
  static Future<String?> createProduct(
      String name, String category, String unit) async {
    try {
      final response = await http
          .post(
            Uri.parse('$baseUrl/products'),
            headers: await _headers(),
            body: jsonEncode(
                {'name': name, 'category': category, 'unit': unit}),
          )
          .timeout(const Duration(seconds: 10));
      if (response.statusCode == 201) return null;
      return _errorMessage(response);
    } catch (e) {
      return "Can't reach the server.";
    }
  }

  /// Returns null on success, or an error message.
  static Future<String?> updateProduct(
      int id, String name, String category, String unit) async {
    try {
      final response = await http
          .put(
            Uri.parse('$baseUrl/products/$id'),
            headers: await _headers(),
            body: jsonEncode(
                {'name': name, 'category': category, 'unit': unit}),
          )
          .timeout(const Duration(seconds: 10));
      if (response.statusCode == 200) return null;
      return _errorMessage(response);
    } catch (e) {
      return "Can't reach the server.";
    }
  }

  /// Returns null on success, or an error message.
  static Future<String?> deleteProduct(int id) async {
    try {
      final response = await http
          .delete(
            Uri.parse('$baseUrl/products/$id'),
            headers: await _headers(),
          )
          .timeout(const Duration(seconds: 10));
      if (response.statusCode == 200) return null;
      return _errorMessage(response);
    } catch (e) {
      return "Can't reach the server.";
    }
  }

   /// Returns null on success, or an error message.
static Future<String?> deleteAdvisory(int id) async {
  try {
    final response = await http
        .delete(
          Uri.parse('$baseUrl/advisory/$id'),
          headers: await _headers(),
        )
        .timeout(const Duration(seconds: 10));
    if (response.statusCode == 200) return null;
    return _errorMessage(response);
  } catch (e) {
    return "Can't reach the server.";
  }
}
 
  // ---------- Messages ----------

  static Future<List<dynamic>> getInbox() => _getList('/messages/inbox');

  static Future<List<dynamic>> getConversation(int userId) =>
      _getList('/messages/with/$userId');

  /// Returns null on success, or an error message.
  static Future<String?> sendMessage(
      int receiverId, String body, int? listingId) async {
    try {
      final data = <String, dynamic>{'receiver_id': receiverId, 'body': body};
      if (listingId != null) data['listing_id'] = listingId;
      final response = await http
          .post(
            Uri.parse('$baseUrl/messages'),
            headers: await _headers(),
            body: jsonEncode(data),
          )
          .timeout(const Duration(seconds: 10));
      if (response.statusCode == 201) return null;
      return _errorMessage(response);
    } catch (e) {
      return "Can't reach the server.";
    }
  }

  /// Success: the current user map (id, full_name, role...).
  /// Failure: {'error': 'message'}.
  static Future<Map<String, dynamic>> getMe() async {
    try {
      final response = await http
          .get(Uri.parse('$baseUrl/users/me'), headers: await _headers())
          .timeout(const Duration(seconds: 10));
      if (response.statusCode == 200) {
        return jsonDecode(response.body) as Map<String, dynamic>;
      }
      return {'error': _errorMessage(response)};
    } catch (e) {
      return {'error': "Can't reach the server."};
    }
  }


  // ---------- Farmers ----------

  /// Success: the farmer map (id, full_name, phone, district).
  /// Failure: {'error': 'message'}.
  static Future<Map<String, dynamic>> getFarmer(int farmerId) async {
    try {
      final response = await http
          .get(
            Uri.parse('$baseUrl/farmers/$farmerId'),
            headers: await _headers(),
          )
          .timeout(const Duration(seconds: 10));
      if (response.statusCode == 200) {
        return jsonDecode(response.body) as Map<String, dynamic>;
      }
      return {'error': _errorMessage(response)};
    } catch (e) {
      return {'error': "Can't reach the server."};
    }
  }

  // ---------- Buyers ----------

  /// Success: the buyer map (id, full_name, phone, district).
  /// Failure: {'error': 'message'}.
  static Future<Map<String, dynamic>> getBuyer(int buyerId) async {
    try {
      final response = await http
          .get(
            Uri.parse('$baseUrl/buyers/$buyerId'),
            headers: await _headers(),
          )
          .timeout(const Duration(seconds: 10));
      if (response.statusCode == 200) {
        return jsonDecode(response.body) as Map<String, dynamic>;
      }
      return {'error': _errorMessage(response)};
    } catch (e) {
      return {'error': "Can't reach the server."};
    }
  }

  // ---------- Orders ----------

  static Future<List<dynamic>> getMyOrders() => _getList('/orders/mine');

  static Future<List<dynamic>> getReceivedOrders() =>
      _getList('/orders/received');

  /// Success: {'id': newOrderId}. Failure: {'error': 'message'}.
  static Future<Map<String, dynamic>> placeOrder(
      int listingId, double quantity) async {
    try {
      final response = await http
          .post(
            Uri.parse('$baseUrl/orders'),
            headers: await _headers(),
            body: jsonEncode({'listing_id': listingId, 'quantity': quantity}),
          )
          .timeout(const Duration(seconds: 10));
      if (response.statusCode == 201) {
        return {'id': jsonDecode(response.body)['id']};
      }
      return {'error': _errorMessage(response)};
    } catch (e) {
      return {'error': "Can't reach the server."};
    }
  }

  /// Shared helper for the order PUT actions.
  /// Returns null on success, or an error message.
  static Future<String?> _orderAction(int orderId, String action) async {
    try {
      final response = await http
          .put(
            Uri.parse('$baseUrl/orders/$orderId/$action'),
            headers: await _headers(),
          )
          .timeout(const Duration(seconds: 10));
      if (response.statusCode == 200) return null;
      return _errorMessage(response);
    } catch (e) {
      return "Can't reach the server.";
    }
  }

  static Future<String?> cancelOrder(int orderId) =>
      _orderAction(orderId, 'cancel');

  static Future<String?> acceptOrder(int orderId) =>
      _orderAction(orderId, 'accept');

  static Future<String?> rejectOrder(int orderId) =>
      _orderAction(orderId, 'reject');

  // ---------- Listings ----------

  /// Success: {'id': newListingId}. Failure: {'error': 'message'}.
  static Future<Map<String, dynamic>> createListing(
      Map<String, dynamic> data) async {
    try {
      final response = await http
          .post(
            Uri.parse('$baseUrl/listings'),
            headers: await _headers(),
            body: jsonEncode(data),
          )
          .timeout(const Duration(seconds: 10));
      if (response.statusCode == 201) {
        return {'id': jsonDecode(response.body)['id']};
      }
      return {'error': _errorMessage(response)};
    } catch (e) {
      return {'error': "Can't reach the server."};
    }
  }

  /// Returns null on success, or an error message.
  static Future<String?> updateListing(
      int listingId, Map<String, dynamic> data) async {
    try {
      final response = await http
          .put(
            Uri.parse('$baseUrl/listings/$listingId'),
            headers: await _headers(),
            body: jsonEncode(data),
          )
          .timeout(const Duration(seconds: 10));
      if (response.statusCode == 200) return null;
      return _errorMessage(response);
    } catch (e) {
      return "Can't reach the server.";
    }
  }

  /// Returns null on success, or an error message.
  static Future<String?> deleteListing(int listingId) async {
    try {
      final response = await http
          .delete(
            Uri.parse('$baseUrl/listings/$listingId'),
            headers: await _headers(),
          )
          .timeout(const Duration(seconds: 10));
      if (response.statusCode == 200 || response.statusCode == 204) {
        return null;
      }
      return _errorMessage(response);
    } catch (e) {
      return "Can't reach the server.";
    }
  }

  /// Works out the real image type from the file's first bytes.
  static MediaType? _imageType(List<int> b) {
    if (b.length > 3 && b[0] == 0xFF && b[1] == 0xD8 && b[2] == 0xFF) {
      return MediaType('image', 'jpeg');
    }
    if (b.length > 8 &&
        b[0] == 0x89 &&
        b[1] == 0x50 &&
        b[2] == 0x4E &&
        b[3] == 0x47) {
      return MediaType('image', 'png');
    }
    if (b.length > 12 &&
        b[0] == 0x52 &&
        b[1] == 0x49 &&
        b[2] == 0x46 &&
        b[3] == 0x46 &&
        b[8] == 0x57 &&
        b[9] == 0x45 &&
        b[10] == 0x42 &&
        b[11] == 0x50) {
      return MediaType('image', 'webp');
    }
    return null;
  }

  /// Returns null on success, or an error message.
  static Future<String?> uploadListingImage(
      int listingId, String filePath) async {
    try {
      final bytes = await File(filePath).readAsBytes();
      final type = _imageType(bytes);
      if (type == null) {
        return 'Please choose a JPG, PNG or WEBP photo.';
      }
      final ext = type.subtype == 'jpeg' ? 'jpg' : type.subtype;

      final token = await TokenStorage.getToken();
      final request = http.MultipartRequest(
        'POST',
        Uri.parse('$baseUrl/listings/$listingId/image'),
      );
      request.headers['Authorization'] = 'Bearer $token';
      request.headers.addAll(_ngrok);
      request.files.add(http.MultipartFile.fromBytes(
        'file',
        bytes,
        filename: 'photo.$ext',
        contentType: type,
      ));
      final streamed =
          await request.send().timeout(const Duration(seconds: 30));
      final response = await http.Response.fromStream(streamed);
      if (response.statusCode == 200) return null;
      return _errorMessage(response);
    } catch (e) {
      return "Couldn't upload the photo.";
    }
  }
}
