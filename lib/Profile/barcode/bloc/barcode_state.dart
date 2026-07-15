import 'package:equatable/equatable.dart';

/// Base state class for barcode lifecycle.
abstract class BarcodeState extends Equatable {
  const BarcodeState();

  @override
  List<Object?> get props => [];
}

/// Initial state of the barcode screen.
class BarcodeInitial extends BarcodeState {}

/// State representing active barcode loading.
class BarcodeLoading extends BarcodeState {}

/// State representing successfully loaded barcode.
class BarcodeLoaded extends BarcodeState {
  final String barcodeData;

  const BarcodeLoaded(this.barcodeData);

  @override
  List<Object?> get props => [barcodeData];
}

/// State representing a failure during barcode loading.
class BarcodeError extends BarcodeState {
  final String message;

  const BarcodeError(this.message);

  @override
  List<Object?> get props => [message];
}
