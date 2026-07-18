import 'package:equatable/equatable.dart';

/// Base event class for barcode operations.
abstract class BarcodeEvent extends Equatable {
  const BarcodeEvent();

  @override
  List<Object?> get props => [];
}

/// Triggers loading/fetching of the barcode from the backend.
class LoadBarcodeEvent extends BarcodeEvent {
  const LoadBarcodeEvent();
}
