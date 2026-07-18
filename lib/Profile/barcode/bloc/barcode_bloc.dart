import 'dart:developer' as dev;
import 'package:flutter_bloc/flutter_bloc.dart';
import '../services/barcode_service.dart';
import 'barcode_event.dart';
import 'barcode_state.dart';

/// BLoC class responsible for managing the barcode fetching state.
class BarcodeBloc extends Bloc<BarcodeEvent, BarcodeState> {
  final BarcodeService barcodeService;

  BarcodeBloc(this.barcodeService) : super(BarcodeInitial()) {
    on<LoadBarcodeEvent>(_onLoadBarcode);
  }

  Future<void> _onLoadBarcode(
    LoadBarcodeEvent event,
    Emitter<BarcodeState> emit,
  ) async {
    dev.log(
      'LoadBarcodeEvent received: starting barcode loading flow',
      name: 'BarcodeBloc',
    );
    emit(BarcodeLoading());
    try {
      final barcode = await barcodeService.fetchEmployeeBarcode();
      if (barcode != null) {
        dev.log(
          'Barcode loaded successfully from service: $barcode',
          name: 'BarcodeBloc',
        );
        emit(BarcodeLoaded(barcode));
      } else {
        const errorMsg = 'No RFID/Badge Number configured in Odoo';
        dev.log('Warning: $errorMsg', name: 'BarcodeBloc');
        emit(const BarcodeError(errorMsg));
      }
    } catch (e) {
      final rawError = e.toString();
      dev.log(
        'Error during Odoo barcode fetch: $rawError',
        name: 'BarcodeBloc',
        error: e,
      );

      String friendlyKey = 'Failed to load barcode. Please try again later.';

      if (rawError.startsWith('Exception: ')) {
        friendlyKey = rawError.replaceFirst('Exception: ', '');
      } else if (rawError.contains('profil publik') ||
          rawError.toLowerCase().contains('access') ||
          rawError.toLowerCase().contains('permission')) {
        friendlyKey =
            'You do not have permission to access barcode data. Please contact your administrator.';
      } else if (rawError.toLowerCase().contains('socketexception') ||
          rawError.toLowerCase().contains('timeout') ||
          rawError.toLowerCase().contains('failed host')) {
        friendlyKey =
            'Connection to Odoo server failed. Please check your internet connection.';
      }

      emit(BarcodeError(friendlyKey));
    }
  }
}
