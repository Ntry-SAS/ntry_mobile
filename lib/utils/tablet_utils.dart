import 'package:flutter/material.dart';

const double kTabletBreakpoint = 768.0;
const double kSidebarWidth = 240.0;
const double kContentMaxWidth = 960.0;
const double kFormMaxWidth = 640.0;

// Uses shortestSide so the check is stable in both portrait and landscape.
bool isTabletDevice(BuildContext context) =>
    MediaQuery.of(context).size.shortestSide >= kTabletBreakpoint;
