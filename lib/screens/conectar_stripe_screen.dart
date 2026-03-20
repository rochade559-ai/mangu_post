import 'package:flutter/material.dart';
import 'package:flutter_stripe/flutter_stripe.dart';

class ConectarStripeScreen extends StatefulWidget {
  @override
  _ConectarStripeScreenState createState() => _ConectarStripeScreenState();
}

class _ConectarStripeScreenState extends State<ConectarStripeScreen> {
  String? _status;

  @override
  void initState() {
    super.initState();
    _connectStripe();
  }

  Future<void> _connectStripe() async {
    // Assume we have a method to connect to Stripe
    try {
      setState(() => _status = 'Connecting to Stripe...');
      await StripeClient.connect();
      setState(() => _status = 'Connection successful!');
      // Automatic navigation after connection
      await Future.delayed(Duration(seconds: 2)); // timeout handling
      Navigator.of(context).pushReplacementNamed('/home');
    } catch (e) {
      setState(() => _status = 'Failed to connect to Stripe: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text('Connect to Stripe')), 
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: <Widget>[
            if (_status != null) Text(_status!),
            SizedBox(height: 20),
            ElevatedButton(
              onPressed: _connectStripe,
              child: Text('Retry'),
            )
          ],
        ),
      ),
    );
  }
}