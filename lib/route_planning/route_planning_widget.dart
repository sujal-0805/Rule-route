import '/flutter_flow/flutter_flow_theme.dart';
import '/flutter_flow/flutter_flow_util.dart';
import '/custom_code/widgets/index.dart' as custom_widgets;
import 'package:flutter/material.dart';
import 'route_planning_model.dart';
export 'route_planning_model.dart';

class RoutePlanningWidget extends StatefulWidget {
  const RoutePlanningWidget({super.key});

  static String routeName = 'RoutePlanning';
  static String routePath = '/routePlanning';

  @override
  State<RoutePlanningWidget> createState() => _RoutePlanningWidgetState();
}

class _RoutePlanningWidgetState extends State<RoutePlanningWidget> {
  late RoutePlanningModel _model;

  final scaffoldKey = GlobalKey<ScaffoldState>();

  @override
  void initState() {
    super.initState();
    _model = createModel(context, () => RoutePlanningModel());
  }

  @override
  void dispose() {
    _model.dispose();

    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () {
        FocusScope.of(context).unfocus();
        FocusManager.instance.primaryFocus?.unfocus();
      },
      child: Scaffold(
        key: scaffoldKey,
        backgroundColor: FlutterFlowTheme.of(context).primaryBackground,
        body: SafeArea(
          top: true,
          child: Container(
            width: double.infinity,
            height: double.infinity,
            child: custom_widgets.RouteNavigation(
              width: double.infinity,
              height: double.infinity,
              onExitNavigation: () async {},
            ),
          ),
        ),
      ),
    );
  }
}
