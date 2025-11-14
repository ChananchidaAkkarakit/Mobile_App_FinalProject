// ==== Capacity helpers (Dart) ให้ logic ตรงกับเว็บ ====

// เพดาน mm เริ่มต้น (เหมือนเว็บที่ใช้ MAX_MM = 200)
const int kDefaultMaxMm = 200;

int clamp0to100(num n) => n.isFinite ? n.clamp(0, 100).round() : 0;

/// แปลง mm -> percent (0–100) โดย "กลับด้านสเกล"
/// ตัวอย่าง: mm = 0  => 100% (เต็ม)
///           mm = max => 0%   (ว่าง)
int mmToPercent(num? mm, {int max = kDefaultMaxMm}) {
  if (mm == null || !mm.isFinite) return 0;
  final pct = 100 - (mm / max) * 100; // ⬅️ กลับด้านสเกลให้ตรงกับเว็บ
  return clamp0to100(pct);
}

/// ตัวช่วย: รับค่าทุกรูปแบบแล้ว normalize เป็นเปอร์เซ็นต์ 0–100
/// - 0..1   => คูณ 100
/// - 0..100 => ใช้ตามนั้น
/// - >100   => มองเป็นหน่วย mm แล้วแปลงตาม maxMm (สเกลกลับด้าน)
int anyToPercent(num? value, {int maxMm = kDefaultMaxMm}) {
  if (value == null || !value.isFinite) return 0;
  final v = value.toDouble();
  if (v >= 0 && v <= 1) return clamp0to100(v * 100);         // ratio
  if (v > 0 && v <= 100) return clamp0to100(v);               // already %
  // > 100 => มองเป็น mm
  return mmToPercent(v, max: maxMm);
}

/// เลือกใช้ capacity_percent จาก DB ก่อน (normalize ให้ครอบคลุมทุกสเกล)
/// ถ้าไม่มีค่อยใช้ค่า mm (capacity_mm หรือ legacy capacity)
int getCapacityPercent({
  num? capacityPercent, // อาจเป็น 0–1 หรือ 0–100 จาก view v_slots
  num? capacityMm,      // mm จาก view v_slots
  num? capacity,        // legacy mm
  int maxMm = kDefaultMaxMm,
}) {
  if (capacityPercent != null && capacityPercent.isFinite) {
    return anyToPercent(capacityPercent, maxMm: maxMm);
  }

  final mm = (capacityMm?.isFinite == true ? capacityMm : null) ??
             (capacity?.isFinite == true ? capacity : null);

  if (mm != null) {
    // รองรับกรณีฝั่งอื่นส่งมาเป็นเปอร์เซ็นต์เกิน 100 โดยไม่ตั้งใจ
    // anyToPercent จะจัดการให้ (ถ้า >100 จะตีเป็น mm)
    return anyToPercent(mm, maxMm: maxMm);
  }

  return 0;
}

/// แสดงเป็น "xx%"
String formatCapacityText(num? percent) {
  final p = clamp0to100(percent ?? 0);
  return "$p%";
}
