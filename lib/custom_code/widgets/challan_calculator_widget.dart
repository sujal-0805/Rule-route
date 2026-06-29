// Automatic FlutterFlow imports
import '/backend/schema/structs/index.dart';
import '/flutter_flow/flutter_flow_theme.dart';
import '/flutter_flow/flutter_flow_util.dart';
import 'index.dart'; // Imports other custom widgets
import 'package:flutter/material.dart';
// Begin custom widget code
// DO NOT REMOVE OR MODIFY THE CODE ABOVE!

import '/custom_code/drivelegal_database.dart';

class ChallanCalculatorWidget extends StatefulWidget {
  const ChallanCalculatorWidget({
    super.key,
    this.width,
    this.height,
    this.initialCountry,
    this.initialVehicleType,
    this.onCalculationChanged,
  });

  final double? width;
  final double? height;
  final String? initialCountry; // e.g., "np", "bd", "lk"
  final String? initialVehicleType; // e.g., "Car", "Bike", "Truck"

  // Updated signature to resolve the parser warning
  final Future Function(double totalFine, List<String> selectedList)?
      onCalculationChanged;

  @override
  State<ChallanCalculatorWidget> createState() =>
      _ChallanCalculatorWidgetState();
}

class _ChallanCalculatorWidgetState extends State<ChallanCalculatorWidget> {
  String _selectedCountry = "np";
  String _selectedVehicle = "Car";
  String _searchQuery = "";

  List<Map<String, dynamic>> _filteredViolations = [];
  final Set<Map<String, dynamic>> _selectedViolations = {};

  @override
  void initState() {
    super.initState();
    _selectedCountry = widget.initialCountry ?? "np";
    _selectedVehicle = widget.initialVehicleType ?? "Car";
    _updateViolationList();
  }

  @override
  void didUpdateWidget(covariant ChallanCalculatorWidget oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.initialCountry != oldWidget.initialCountry ||
        widget.initialVehicleType != oldWidget.initialVehicleType) {
      setState(() {
        _selectedCountry = widget.initialCountry ?? _selectedCountry;
        _selectedVehicle = widget.initialVehicleType ?? _selectedVehicle;
      });
      _updateViolationList();
    }
  }

  void _updateViolationList() {
    List<Map<String, dynamic>> temp = [];

    for (var violation in DriveLegalDatabase.violations) {
      final isCountryMatch = violation["country"].toString().toLowerCase() ==
          _selectedCountry.toLowerCase();

      final isVehicleMatch =
          violation["vehicle_type"].toString().toLowerCase() ==
                  _selectedVehicle.toLowerCase() ||
              violation["vehicle_type"].toString().toLowerCase() == "all";

      if (isCountryMatch && isVehicleMatch) {
        temp.add(violation);
      }
    }

    setState(() {
      _filteredViolations = temp;
      _selectedViolations.clear(); // Clear selections when filters change
    });
    _triggerCallback();
  }

  void _filterBySearch(String query) {
    setState(() {
      _searchQuery = query;
    });
  }

  List<Map<String, dynamic>> _getDisplayedViolations() {
    if (_searchQuery.isEmpty) {
      return _filteredViolations;
    }
    return _filteredViolations.where((violation) {
      final String name =
          (violation["violation"] ?? "").toString().toLowerCase();
      final String section =
          (violation["section"] ?? "").toString().toLowerCase();
      return name.contains(_searchQuery.toLowerCase()) ||
          section.contains(_searchQuery.toLowerCase());
    }).toList();
  }

  double get _totalFine {
    double total = 0.0;
    for (var item in _selectedViolations) {
      total += double.tryParse(item["fine_min"].toString()) ?? 0.0;
    }
    return total;
  }

  String _getCurrencyCode() {
    switch (_selectedCountry.toLowerCase()) {
      case "np":
        return "NPR";
      case "bd":
        return "BDT";
      case "lk":
        return "LKR";
      case "th":
        return "THB";
      case "mm":
        return "MMK";
      case "bt":
        return "BTN";
      default:
        return "NPR";
    }
  }

  void _triggerCallback() {
    if (widget.onCalculationChanged != null) {
      widget.onCalculationChanged!(
        _totalFine,
        _selectedViolations
            .map((e) => (e["violation"] ?? "").toString())
            .toList(),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final displayedList = _getDisplayedViolations();

    return Container(
      width: widget.width ?? double.infinity,
      height: widget.height ?? 600.0,
      color: Colors.white,
      child: Column(
        children: [
          // Filter Row (Country & Vehicle Selection)
          Padding(
            padding:
                const EdgeInsets.symmetric(horizontal: 12.0, vertical: 8.0),
            child: Row(
              children: [
                Expanded(
                  child: DropdownButtonFormField<String>(
                    value: _selectedCountry,
                    decoration: const InputDecoration(
                      labelText: "Country",
                      contentPadding:
                          EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                      border: OutlineInputBorder(),
                    ),
                    items: const [
                      DropdownMenuItem(value: "np", child: Text("Nepal")),
                      DropdownMenuItem(value: "bd", child: Text("Bangladesh")),
                      DropdownMenuItem(value: "lk", child: Text("Sri Lanka")),
                      DropdownMenuItem(value: "th", child: Text("Thailand")),
                      DropdownMenuItem(value: "mm", child: Text("Myanmar")),
                      DropdownMenuItem(value: "bt", child: Text("Bhutan")),
                    ],
                    onChanged: (val) {
                      if (val != null) {
                        setState(() {
                          _selectedCountry = val;
                        });
                        _updateViolationList();
                      }
                    },
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: DropdownButtonFormField<String>(
                    value: _selectedVehicle,
                    decoration: const InputDecoration(
                      labelText: "Vehicle",
                      contentPadding:
                          EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                      border: OutlineInputBorder(),
                    ),
                    items: const [
                      DropdownMenuItem(value: "Car", child: Text("Car")),
                      DropdownMenuItem(value: "Bike", child: Text("Bike")),
                      DropdownMenuItem(value: "Truck", child: Text("Truck")),
                    ],
                    onChanged: (val) {
                      if (val != null) {
                        setState(() {
                          _selectedVehicle = val;
                        });
                        _updateViolationList();
                      }
                    },
                  ),
                ),
              ],
            ),
          ),

          // Search Bar
          Padding(
            padding:
                const EdgeInsets.symmetric(horizontal: 12.0, vertical: 4.0),
            child: TextField(
              onChanged: _filterBySearch,
              decoration: InputDecoration(
                hintText: "Search local violations...",
                prefixIcon: const Icon(Icons.search, size: 20),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(8.0),
                ),
                contentPadding: const EdgeInsets.symmetric(vertical: 8),
              ),
            ),
          ),

          // Violations List View
          Expanded(
            child: displayedList.isEmpty
                ? const Center(
                    child: Text(
                      "No matching violation rules found.",
                      style: TextStyle(color: Colors.black45),
                    ),
                  )
                : ListView.builder(
                    itemCount: displayedList.length,
                    itemBuilder: (context, index) {
                      final item = displayedList[index];
                      final String violationName =
                          (item["violation"] ?? "Rule").toString();
                      final String fineAmount =
                          (item["fine_min"] ?? "0").toString();
                      final String section = (item["section"] ?? "").toString();
                      final isSelected = _selectedViolations.contains(item);

                      return CheckboxListTile(
                        title: Text(
                          violationName,
                          style: const TextStyle(
                            fontWeight: FontWeight.w600,
                            fontSize: 13,
                          ),
                        ),
                        subtitle: Text(
                          section.isNotEmpty
                              ? "Section: $section • Fine: $fineAmount ${_getCurrencyCode()}"
                              : "Fine: $fineAmount ${_getCurrencyCode()}",
                          style:
                              const TextStyle(fontSize: 11, color: Colors.grey),
                        ),
                        value: isSelected,
                        activeColor: const Color(0xFF1A73E8),
                        onChanged: (bool? checked) {
                          setState(() {
                            if (checked == true) {
                              _selectedViolations.add(item);
                            } else {
                              _selectedViolations.remove(item);
                            }
                          });
                          _triggerCallback();
                        },
                      );
                    },
                  ),
          ),

          // Summary Panel
          Container(
            padding: const EdgeInsets.all(16.0),
            decoration: BoxDecoration(
              color: Colors.grey[50],
              border: const Border(
                top: BorderSide(color: Color(0xFFEEEEEE), width: 1),
              ),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      "Selected: ${_selectedViolations.length} offenses",
                      style:
                          const TextStyle(fontSize: 12, color: Colors.black54),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      "₹ ${_totalFine.toStringAsFixed(0)} ${_getCurrencyCode()}",
                      style: const TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFFD32F2F),
                      ),
                    ),
                  ],
                ),
                ElevatedButton(
                  onPressed: _selectedViolations.isNotEmpty
                      ? () {
                          _triggerCallback();
                        }
                      : null,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF1A73E8),
                    padding: const EdgeInsets.symmetric(
                        horizontal: 20, vertical: 12),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                  child: const Text(
                    "Confirm Fines",
                    style: TextStyle(
                        color: Colors.white, fontWeight: FontWeight.bold),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
