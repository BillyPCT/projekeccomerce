
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

class ChatScreen extends StatefulWidget {
  const ChatScreen({super.key});

  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class ChatMessage {
  final String text;
  final bool isUser;
  final DateTime timestamp;

  ChatMessage({
    required this.text,
    required this.isUser,
    required this.timestamp,
  });
}

class _ChatScreenState extends State<ChatScreen> {
  final TextEditingController _messageController =
      TextEditingController();

  final ScrollController _scrollController =
      ScrollController();

  bool _isLoading = false;

  // GANTI DENGAN API KEY BARU
  static const String apiKey =
      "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";

  static const String model =
      "llama-3.3-70b-versatile";

  final List<ChatMessage> _messages = [
    ChatMessage(
      text:
          "Halo 👋 Selamat datang di CoffeeMarket.\nSaya chatbot AI yang siap membantu Anda.",
      isUser: false,
      timestamp: DateTime.now(),
    ),
  ];

  Future<void> _sendMessage() async {
    final text = _messageController.text.trim();

    if (text.isEmpty || _isLoading) return;

    setState(() {
      _messages.add(
        ChatMessage(
          text: text,
          isUser: true,
          timestamp: DateTime.now(),
        ),
      );

      _isLoading = true;
    });

    _messageController.clear();

    _scrollToBottom();

    try {
      final List<Map<String, String>> messages = [
        {
          "role": "system",
          "content":
              "Kamu adalah customer service AI CoffeeMarket yang ramah, profesional dan membantu pelanggan."
        }
      ];

      for (final msg in _messages) {
        messages.add({
          "role": msg.isUser ? "user" : "assistant",
          "content": msg.text,
        });
      }

      final response = await http.post(
        Uri.parse(
          "https://api.groq.com/openai/v1/chat/completions",
        ),
        headers: {
          "Content-Type": "application/json",
          "Authorization": "Bearer $apiKey",
        },
        body: jsonEncode({
          "model": model,
          "messages": messages,
          "temperature": 0.7,
          "max_tokens": 1024,
        }),
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);

        final reply =
            data["choices"][0]["message"]["content"];

        setState(() {
          _messages.add(
            ChatMessage(
              text: reply,
              isUser: false,
              timestamp: DateTime.now(),
            ),
          );
        });
      } else {
        final data = jsonDecode(response.body);

        setState(() {
          _messages.add(
            ChatMessage(
              text:
                  "⚠️ Error: ${data["error"]?["message"] ?? "Unknown error"}",
              isUser: false,
              timestamp: DateTime.now(),
            ),
          );
        });
      }
    } catch (e) {
      setState(() {
        _messages.add(
          ChatMessage(
            text:
                "⚠️ Tidak dapat terhubung ke server AI.",
            isUser: false,
            timestamp: DateTime.now(),
          ),
        );
      });
    } finally {
      setState(() {
        _isLoading = false;
      });

      _scrollToBottom();
    }
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: const Duration(
            milliseconds: 300,
          ),
          curve: Curves.easeOut,
        );
      }
    });
  }

  String _formatTime(DateTime dateTime) {
    return "${dateTime.hour.toString().padLeft(2, '0')}:${dateTime.minute.toString().padLeft(2, '0')}";
  }

  @override
  void dispose() {
    _messageController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFFAF9F6),
      appBar: AppBar(
        elevation: 0,
        backgroundColor: const Color(0xFF6F4E37),
        foregroundColor: Colors.white,
        title: Column(
          crossAxisAlignment:
              CrossAxisAlignment.start,
          children: [
            const Text(
              "CoffeeMarket AI",
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
              ),
            ),
            Text(
              _isLoading
                  ? "Sedang mengetik..."
                  : "Online",
              style: const TextStyle(
                fontSize: 12,
              ),
            ),
          ],
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.delete_outline),
            onPressed: () {
              setState(() {
                _messages.clear();

                _messages.add(
                  ChatMessage(
                    text:
                        "Halo 👋 Ada yang bisa saya bantu?",
                    isUser: false,
                    timestamp: DateTime.now(),
                  ),
                );
              });
            },
          )
        ],
      ),
      body: Column(
        children: [
          Expanded(
            child: ListView.builder(
              controller: _scrollController,
              padding:
                  const EdgeInsets.all(16),
              itemCount:
                  _messages.length +
                      (_isLoading ? 1 : 0),
              itemBuilder:
                  (context, index) {
                if (index ==
                    _messages.length) {
                  return const Padding(
                    padding:
                        EdgeInsets.all(12),
                    child: Row(
                      children: [
                        SizedBox(
                          width: 18,
                          height: 18,
                          child:
                              CircularProgressIndicator(
                            strokeWidth: 2,
                          ),
                        ),
                        SizedBox(width: 12),
                        Text(
                          "AI sedang mengetik...",
                        )
                      ],
                    ),
                  );
                }

                return _ChatBubble(
                  message:
                      _messages[index],
                  time:
                      _formatTime(
                    _messages[index]
                        .timestamp,
                  ),
                );
              },
            ),
          ),

          Container(
            padding:
                const EdgeInsets.all(16),
            color: Colors.white,
            child: SafeArea(
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller:
                          _messageController,
                      maxLines: null,
                      decoration:
                          InputDecoration(
                        hintText:
                            "Ketik pesan...",
                        border:
                            OutlineInputBorder(
                          borderRadius:
                              BorderRadius.circular(
                                  20),
                        ),
                      ),
                      onSubmitted:
                          (_) =>
                              _sendMessage(),
                    ),
                  ),
                  const SizedBox(width: 8),
                  FloatingActionButton(
                    mini: true,
                    backgroundColor:
                        const Color(
                            0xFF6F4E37),
                    onPressed:
                        _isLoading
                            ? null
                            : _sendMessage,
                    child: const Icon(
                      Icons.send,
                      color:
                          Colors.white,
                    ),
                  )
                ],
              ),
            ),
          )
        ],
      ),
    );
  }
}

class _ChatBubble extends StatelessWidget {
  final ChatMessage message;
  final String time;

  const _ChatBubble({
    required this.message,
    required this.time,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding:
          const EdgeInsets.only(bottom: 12),
      child: Row(
        mainAxisAlignment:
            message.isUser
                ? MainAxisAlignment.end
                : MainAxisAlignment.start,
        children: [
          if (!message.isUser)
            Container(
              width: 34,
              height: 34,
              decoration:
                  BoxDecoration(
                color: const Color(
                    0xFF6F4E37),
                borderRadius:
                    BorderRadius.circular(
                        8),
              ),
              child: const Icon(
                Icons.smart_toy,
                color: Colors.white,
                size: 18,
              ),
            ),

          const SizedBox(width: 8),

          Flexible(
            child: Container(
              padding:
                  const EdgeInsets.symmetric(
                horizontal: 14,
                vertical: 10,
              ),
              decoration:
                  BoxDecoration(
                color:
                    message.isUser
                        ? const Color(
                            0xFF6F4E37)
                        : Colors.white,
                borderRadius:
                    BorderRadius.circular(
                        12),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black
                        .withOpacity(
                            0.08),
                    blurRadius: 4,
                    offset:
                        const Offset(
                            0, 1),
                  ),
                ],
              ),
              child: Column(
                crossAxisAlignment:
                    message.isUser
                        ? CrossAxisAlignment
                            .end
                        : CrossAxisAlignment
                            .start,
                children: [
                  Text(
                    message.text,
                    style: TextStyle(
                      color:
                          message.isUser
                              ? Colors
                                  .white
                              : Colors
                                  .black,
                    ),
                  ),
                  const SizedBox(
                      height: 4),
                  Text(
                    time,
                    style: TextStyle(
                      fontSize: 11,
                      color:
                          message.isUser
                              ? Colors
                                  .white70
                              : Colors
                                  .grey,
                    ),
                  )
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

