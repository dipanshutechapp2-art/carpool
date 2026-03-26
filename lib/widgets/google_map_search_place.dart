import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:poolmate/constant/constant.dart';
import 'package:poolmate/constant/show_toast_dialog.dart';
import 'package:poolmate/model/map/place_picker_model.dart';
import 'package:poolmate/themes/app_them_data.dart';
import 'package:poolmate/themes/text_field_widget.dart';
import 'package:poolmate/utils/dark_theme_provider.dart';
import 'package:provider/provider.dart';
import 'package:uuid/uuid.dart';
import 'package:http/http.dart' as http;

class GoogleMapSearchPlacesApi extends StatefulWidget {
  const GoogleMapSearchPlacesApi({super.key});

  @override
  GoogleMapSearchPlacesApiState createState() => GoogleMapSearchPlacesApiState();
}

class GoogleMapSearchPlacesApiState extends State<GoogleMapSearchPlacesApi> {
  final _controller = TextEditingController();
  var uuid = const Uuid();
  String? _sessionToken = '1234567890';
  List<dynamic> _placeList = [];
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    _controller.addListener(() {
      _onChanged();
    });
  }

  _onChanged() {
    if (_sessionToken == null) {
      setState(() {
        _sessionToken = uuid.v4();
      });
    }
    getSuggestion(_controller.text);
  }

 void getSuggestion(String input) async {
  // Don't make the API call if input is empty
  if (input.trim().isEmpty) {
    setState(() {
      _placeList = [];
    });
    return;
  }
  
  setState(() {
    _isLoading = true;
  });
  
  try {
    String baseURL = 'https://maps.googleapis.com/maps/api/place/autocomplete/json';
    // URL encode the input parameter
    String encodedInput = Uri.encodeComponent(input);
    String request = '$baseURL?input=$encodedInput&key=AIzaSyDqPIbaiGa0QfKFCaHTxMEixVroDmfUsq4&sessiontoken=$_sessionToken';
    
    print('Sending request: $request');
    var response = await http.get(Uri.parse(request));
    
    if (response.statusCode == 200) {
      var data = json.decode(response.body);
      print('Response status: ${data['status']}');
      
      if (data['status'] == 'OK') {
        setState(() {
          _placeList = data['predictions'];
          _isLoading = false;
        });
      } else {
        print('API error: ${data['status']} - ${data['error_message'] ?? 'No error message'}');
        setState(() {
          _placeList = [];
          _isLoading = false;
        });
      }
    } else {
      throw Exception('Failed to load predictions: ${response.statusCode}');
    }
  } catch (e) {
    print('Exception occurred: $e');
    setState(() {
      _placeList = [];
      _isLoading = false;
    });
  }
}

  Future<PlaceDetailsModel?> getLatLang(String placeId) async {
    PlaceDetailsModel? placeDetailsModel;
    try {
      String baseURL = 'https://maps.googleapis.com/maps/api/place/details/json';
      String request = '$baseURL?placeid=$placeId&key=AIzaSyDqPIbaiGa0QfKFCaHTxMEixVroDmfUsq4';
      var response = await http.get(Uri.parse(request));
      
      print('Details request: $request');
      print('Response status: ${response.statusCode}');
      
      if (response.statusCode == 200) {
        var data = json.decode(response.body);
        if (data['status'] == 'OK') {
          placeDetailsModel = PlaceDetailsModel.fromJson(data);
          print('Place details fetched successfully');
        } else {
          print('API error: ${data['status']} - ${data['error_message'] ?? 'No error message'}');
        }
      } else {
        throw Exception('Failed to load place details: ${response.statusCode}');
      }
    } catch (e) {
      print('Exception fetching place details: $e');
    }
    return placeDetailsModel;
  }

  @override
  Widget build(BuildContext context) {
    final themeChange = Provider.of<DarkThemeProvider>(context);
    return Scaffold(
      backgroundColor: themeChange.getThem() ? AppThemeData.grey900 : AppThemeData.grey50,
      appBar: AppBar(
        elevation: 0,
       backgroundColor: themeChange.getThem()
              ? AppThemeData.grey800
              : AppThemeData.primary300,
        centerTitle: false,
        leading: InkWell(
          onTap: () {
            Get.back();
          },
          child: Icon(
            Icons.arrow_back,
              color: themeChange.getThem()
                          ? AppThemeData.grey100
                          : AppThemeData.grey100,
          ),
        ),
        title: Text(
          'Search Place',
          style: TextStyle(
               color: themeChange.getThem()
                          ? AppThemeData.grey100
                          : AppThemeData.grey100,
            fontSize: 16,
            fontFamily: AppThemeData.medium,
          ),
        ),
      ),
      body: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.start,
          children: <Widget>[
            TextFieldWidget(
              hintText: 'Search your location here',
              controller: _controller,
              prefix: const Icon(Icons.map),
              suffix: IconButton(
                icon: const Icon(Icons.cancel),
                onPressed: () {
                  _controller.clear();
                  setState(() {
                    _placeList = [];
                  });
                },
              ),
            ),
            if (_isLoading)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 16.0),
                child: Center(
                  child: CircularProgressIndicator(
                    color: themeChange.getThem() ? AppThemeData.primary300 : AppThemeData.primary300,
                  ),
                ),
              ),
            Expanded(
              child: ListView.builder(
                itemCount: _placeList.length,
                itemBuilder: (context, index) {
                  return ListTile(
                    title: Text(
                      _placeList[index]["description"],
                      style: TextStyle(
                        color: themeChange.getThem() ? AppThemeData.grey50 : AppThemeData.grey900,
                        fontSize: 14,
                        fontFamily: AppThemeData.regular,
                      ),
                    ),
                    leading: Icon(
                      Icons.location_on,
                      color: themeChange.getThem() ? AppThemeData.grey300 : AppThemeData.grey600,
                    ),
                    onTap: () async {
                      ShowToastDialog.showLoader("Please wait");
                      try {
                        PlaceDetailsModel? value = await getLatLang(_placeList[index]["place_id"]);
                        ShowToastDialog.closeLoader();
                        if (value != null) {
                          print('Selected place: ${value.result?.formattedAddress}');
                          Get.back(result: value);
                        } else {
                          ShowToastDialog.showToast("Failed to get location details. Please try again.");
                        }
                      } catch (e) {
                        ShowToastDialog.closeLoader();
                        ShowToastDialog.showToast("Error: ${e.toString()}");
                      }
                    },
                  );
                },
              ),
            )
          ],
        ),
      ),
    );
  }
}