// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'local_cart_item.dart';

// **************************************************************************
// TypeAdapterGenerator
// **************************************************************************

class LocalCartItemAdapter extends TypeAdapter<LocalCartItem> {
  @override
  final int typeId = 0;

  @override
  LocalCartItem read(BinaryReader reader) {
    final numOfFields = reader.readByte();
    final fields = <int, dynamic>{
      for (int i = 0; i < numOfFields; i++) reader.readByte(): reader.read(),
    };
    return LocalCartItem(
      productId: fields[0] as String,
      name: fields[1] as String,
      basePriceUSD: fields[2] as double,
      merchantId: fields[3] as String,
      quantity: fields[4] as int,
      merchantName: fields[5] as String,
      imageUrl: fields[6] as String,
      unit: fields[7] as String,
    );
  }

  @override
  void write(BinaryWriter writer, LocalCartItem obj) {
    writer
      ..writeByte(8)
      ..writeByte(0)
      ..write(obj.productId)
      ..writeByte(1)
      ..write(obj.name)
      ..writeByte(2)
      ..write(obj.basePriceUSD)
      ..writeByte(3)
      ..write(obj.merchantId)
      ..writeByte(4)
      ..write(obj.quantity)
      ..writeByte(5)
      ..write(obj.merchantName)
      ..writeByte(6)
      ..write(obj.imageUrl)
      ..writeByte(7)
      ..write(obj.unit);
  }

  @override
  int get hashCode => typeId.hashCode;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is LocalCartItemAdapter &&
          runtimeType == other.runtimeType &&
          typeId == other.typeId;
}
