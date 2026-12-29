import 'dart:convert';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:club_connect_flutter/src/services/api_client.dart';
import 'package:club_connect_flutter/src/models/post_item.dart';

void main() {
  const baseUrl = 'http://127.0.0.1:5001/api';
  final runId = DateTime.now().millisecondsSinceEpoch.toString();
  final testPrefix = 'SQL-MIGRATION-E2E-$runId';

  late http.Client rawClient;
  late ApiClient flutterApiClient;

  String? adminToken;
  String? userToken;
  String? testClubId;
  String? testEventId;
  String? testRsvpId;
  String? testTaskId;

  setUpAll(() async {
    rawClient = http.Client();
    flutterApiClient = ApiClient(baseUrl: baseUrl);

    // 1. Authenticate Synthetic Admin
    final adminLoginRes = await rawClient.post(
      Uri.parse('$baseUrl/auth/login'),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({
        'email': 'e2e_admin@walchandsangli.ac.in',
        'password': 'Password123!',
      }),
    );
    expect(adminLoginRes.statusCode, 200, reason: 'Admin login must succeed');
    final adminData = jsonDecode(adminLoginRes.body);
    adminToken = adminData['token'];
    expect(adminToken, isNotNull);

    // 2. Authenticate Synthetic Regular User
    final userLoginRes = await rawClient.post(
      Uri.parse('$baseUrl/auth/login'),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({
        'email': 'e2e_user@walchandsangli.ac.in',
        'password': 'Password123!',
      }),
    );
    expect(userLoginRes.statusCode, 200, reason: 'User login must succeed');
    final userData = jsonDecode(userLoginRes.body);
    userToken = userData['token'];
    expect(userToken, isNotNull);
  });

  tearDownAll(() async {
    // Cleanup synthetic records created during testing
    if (adminToken != null) {
      if (testTaskId != null && testClubId != null) {
        await rawClient.delete(
          Uri.parse('$baseUrl/tasks/$testTaskId'),
          headers: {'Authorization': 'Bearer $adminToken'},
        );
      }
      if (testEventId != null) {
        await rawClient.delete(
          Uri.parse('$baseUrl/posts/$testEventId'),
          headers: {'Authorization': 'Bearer $adminToken'},
        );
      }
      if (testClubId != null) {
        await rawClient.delete(
          Uri.parse('$baseUrl/clubs/$testClubId'),
          headers: {'Authorization': 'Bearer $adminToken'},
        );
      }
    }
    rawClient.close();
  });

  test('E2E Verification: Backend Health Check responds 200 OK', () async {
    final res = await rawClient.get(Uri.parse('http://127.0.0.1:5001/health'));
    expect(res.statusCode, 200);
    final body = jsonDecode(res.body);
    expect(body['status'], 'ok');
  });

  test('E2E Test A: Website creates Club and Event on local SQL backend', () async {
    expect(adminToken, isNotNull, reason: 'Admin must be authenticated');

    // Create a Club
    final clubRes = await rawClient.post(
      Uri.parse('$baseUrl/clubs'),
      headers: {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $adminToken',
      },
      body: jsonEncode({
        'name': '$testPrefix Club',
        'description': 'E2E Testing Club',
        'category': 'Technical',
        'status': 'active',
      }),
    );
    expect([200, 201], contains(clubRes.statusCode));
    final clubData = jsonDecode(clubRes.body);
    testClubId = (clubData['id'] ?? clubData['_id'])?.toString();
    expect(testClubId, isNotNull);

    // Create an Event
    final eventRes = await rawClient.post(
      Uri.parse('$baseUrl/posts'),
      headers: {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $adminToken',
      },
      body: jsonEncode({
        'title': '$testPrefix Tech Workshop',
        'content': 'Comprehensive Flutter + SQL Migration Workshop',
        'type': 'event',
        'status': 'published',
        'visibility': 'public',
        'clubId': testClubId,
        'clubName': '$testPrefix Club',
        'date': '2026-11-15',
        'time': '10:00 AM',
        'timeFrom': '10:00 AM',
        'timeTo': '1:00 PM',
        'location': 'Mini Audi WCE',
        'locationType': 'campus',
        'totalSessions': 1,
      }),
    );
    expect([200, 201], contains(eventRes.statusCode));
    final eventData = jsonDecode(eventRes.body);
    testEventId = (eventData['id'] ?? eventData['_id'])?.toString();
    expect(testEventId, isNotNull);
    expect(eventData['title'], '$testPrefix Tech Workshop');
  });

  test('E2E Test B: Flutter ApiClient & PostItem model reads event from shared backend', () async {
    expect(testEventId, isNotNull);

    // Fetch using Flutter\'s actual ApiClient
    final response = await flutterApiClient.get('/posts/$testEventId');
    expect(response, isNotNull);
    expect(response is Map<String, dynamic>, isTrue);

    // Parse into Flutter PostItem model
    final postItem = PostItem.fromJson(response as Map<String, dynamic>);
    expect(postItem.id, testEventId);
    expect(postItem.title, '$testPrefix Tech Workshop');
    expect(postItem.clubId, testClubId);
    expect(postItem.location, 'Mini Audi WCE');
    expect(postItem.isEvent, isTrue);
    expect(postItem.isPublished, isTrue);
  });

  test('E2E Test C: Flutter Client submits an RSVP to the event', () async {
    expect(testEventId, isNotNull);

    // Authenticate flutterApiClient with the synthetic user token
    flutterApiClient.setToken(userToken);

    final rsvpResponse = await flutterApiClient.post(
      '/posts/$testEventId/rsvp',
      body: {
        'name': 'E2E User',
        'email': '${testPrefix.toLowerCase()}_user@walchandsangli.ac.in',
        'status': 'attending',
      },
    );

    expect(rsvpResponse, isNotNull);
    expect(rsvpResponse is Map<String, dynamic>, isTrue);
    final rsvpMap = rsvpResponse as Map<String, dynamic>;
    testRsvpId = (rsvpMap['id'] ?? rsvpMap['_id'])?.toString();
    expect(testRsvpId, isNotNull);
    expect(rsvpMap['eventId']?.toString(), testEventId);
  });

  test('E2E Test D: Website/Admin verifies RSVP and updated counts', () async {
    expect(testEventId, isNotNull);

    // Fetch RSVPs through Admin view
    final rsvpsRes = await rawClient.get(
      Uri.parse('$baseUrl/posts/$testEventId/rsvps'),
      headers: {'Authorization': 'Bearer $adminToken'},
    );
    expect(rsvpsRes.statusCode, 200);
    final rsvps = jsonDecode(rsvpsRes.body) as List;
    expect(rsvps.isNotEmpty, isTrue);

    final userRsvp = rsvps.firstWhere(
      (r) => (r['id'] ?? r['_id'])?.toString() == testRsvpId,
      orElse: () => null,
    );
    expect(userRsvp, isNotNull);
    expect(userRsvp['email'], '${testPrefix.toLowerCase()}_user@walchandsangli.ac.in');
    expect(userRsvp['name'], 'E2E User');

    // Verify event rsvps counter was incremented
    final eventCheckRes = await rawClient.get(Uri.parse('$baseUrl/posts/$testEventId'));
    expect(eventCheckRes.statusCode, 200);
    final updatedEvent = jsonDecode(eventCheckRes.body);
    expect(updatedEvent['rsvps'], greaterThanOrEqualTo(1));
  });

  test('E2E Shared Data Operation: Task Creation by Website and status update by Flutter', () async {
    expect(testClubId, isNotNull);

    // 1. Create Task on Website
    final taskRes = await rawClient.post(
      Uri.parse('$baseUrl/tasks'),
      headers: {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $adminToken',
      },
      body: jsonEncode({
        'title': '$testPrefix Stage Setup',
        'description': 'Setup audio-visual equipment',
        'clubId': testClubId,
        'status': 'pending',
        'priority': 'high',
        'dueDate': '2026-11-14',
      }),
    );
    expect([200, 201], contains(taskRes.statusCode));
    final taskData = jsonDecode(taskRes.body);
    testTaskId = (taskData['id'] ?? taskData['_id'])?.toString();
    expect(testTaskId, isNotNull);
    expect(taskData['status'], 'pending');

    // 2. Flutter updates Task status to 'in-progress' then 'completed'
    flutterApiClient.setToken(adminToken);
    final inProgressRes = await flutterApiClient.put(
      '/tasks/$testTaskId',
      body: {'status': 'in-progress'},
    );
    expect(inProgressRes, isNotNull);
    expect(inProgressRes['status'], 'in-progress');

    final updateRes = await flutterApiClient.put(
      '/tasks/$testTaskId',
      body: {'status': 'completed'},
    );
    expect(updateRes, isNotNull);
    expect(updateRes['status'], 'completed');

    // 3. Website re-fetches and confirms updated status
    final getTaskRes = await rawClient.get(
      Uri.parse('$baseUrl/tasks?clubId=$testClubId'),
      headers: {'Authorization': 'Bearer $adminToken'},
    );
    expect(getTaskRes.statusCode, 200);
    final tasksList = jsonDecode(getTaskRes.body) as List;
    final updatedTask = tasksList.firstWhere(
      (t) => (t['id'] ?? t['_id'])?.toString() == testTaskId,
    );
    expect(updatedTask['status'], 'completed');
  });
}
