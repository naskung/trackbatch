import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter_web_plugins/url_strategy.dart';
import 'package:trackbatch/app/app.dart';
import 'package:trackbatch/app/app_dependencies.dart';

void main() {
  usePathUrlStrategy();
  WidgetsFlutterBinding.ensureInitialized();
  SemanticsBinding.instance.ensureSemantics();
  final dependencies = AppDependencies.create();
  dependencies.presence?.start();
  runApp(TrackBatchApp(dependencies: dependencies));
}
