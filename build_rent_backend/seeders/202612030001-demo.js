const bcrypt = require("bcryptjs");
const { randomUUID } = require("node:crypto");
const { offset, days } = require("../src/utils/dates");
const ids = {
  vendors: [
    "11111111-1111-4111-8111-111111111111",
    "22222222-2222-4222-8222-222222222222",
  ],
  customer: "33333333-3333-4333-8333-333333333333",
};
const equipmentId = (n) =>
  `44444444-4444-4444-8444-${String(n).padStart(12, "0")}`;
const bookingId = (n) =>
  `55555555-5555-4555-8555-${String(n).padStart(12, "0")}`;
const blockId = (n) => `66666666-6666-4666-8666-${String(n).padStart(12, "0")}`;
const images = {
  Excavators:
    "https://images.pexels.com/photos/20296265/pexels-photo-20296265.jpeg",
  "Concrete Mixers":
    "https://images.pexels.com/photos/29735764/pexels-photo-29735764.jpeg",
  Drills: "https://images.pexels.com/photos/4981794/pexels-photo-4981794.jpeg",
  Cranes:
    "https://images.pexels.com/photos/20873551/pexels-photo-20873551.jpeg",
};
module.exports = {
  async up(q) {
    if (
      process.env.NODE_ENV === "production" ||
      q.sequelize.options.database !==
        require("../src/config/database")[require("../src/config/env").NODE_ENV]
          .database
    )
      throw Error(
        "Demo seeding requires NODE_ENV matching the CLI database, and cannot run in production",
      );
    const { db, Account, Equipment, Booking, Block } = require("../src/models");
    try {
      await db.transaction(async (transaction) => {
        const people = [
          {
            id: ids.vendors[0],
            firstName: "Ali",
            lastName: "Builders",
            email: "admin@gmail.com",
            role: "vendor",
            password: "admin123",
          },
          {
            id: ids.vendors[1],
            firstName: "Hassan",
            lastName: "Equipment Rentals",
            email: "vendor2@gmail.com",
            role: "vendor",
            password: "vendor123",
          },
          {
            id: ids.customer,
            firstName: "Shahla",
            lastName: "Abbasi",
            email: "user@gmail.com",
            role: "customer",
            password: "user123",
          },
        ];
        for (const p of people) {
          const exists = await Account.findOne({
            where: { email: p.email },
            transaction,
          });
          if (exists && exists.id !== p.id)
            throw Error(
              "Demo email already belongs to a non-seed account; no records changed",
            );
          const { password, ...account } = p;
          await Account.findOrCreate({
            where: { id: p.id },
            defaults: {
              ...account,
              passwordHash: await bcrypt.hash(password, 12),
            },
            transaction,
          });
        }
        const listings = [
          [
            "20-ton Tracked Excavator",
            "Excavators",
            15000,
            "Hydraulic excavator for foundations and site grading. Bucket included; fuel and operator arranged separately.",
          ],
          [
            "Portable 350L Concrete Mixer",
            "Concrete Mixers",
            3000,
            "Tilting drum mixer for small foundations and masonry. Clean drum and tested motor.",
          ],
          [
            "Cordless Hammer Drill Kit",
            "Drills",
            800,
            "18V drill with two batteries, charger and masonry bits for site installation work.",
          ],
          [
            "Tower Crane - Site Lifting",
            "Cranes",
            28000,
            "Tower crane rental for planned construction lifts. Site survey, erection and qualified operator required separately.",
          ],
          [
            "22-ton Hydraulic Excavator",
            "Excavators",
            16500,
            "Tracked excavator suited to bulk earthworks and trenching. Maintained hydraulics and standard digging bucket.",
          ],
          [
            "400L Site Concrete Mixer",
            "Concrete Mixers",
            3500,
            "Heavy-duty rotating drum mixer for slab preparation and brickwork. Daily cleaning required.",
          ],
          [
            "Professional Rotary Hammer Drill",
            "Drills",
            1100,
            "Rotary hammer for concrete anchors and light chiselling, with carry case and bit set.",
          ],
          [
            "Tower Crane - Building Projects",
            "Cranes",
            32000,
            "Crane for multi-storey site material handling. Lift planning and installation quoted separately.",
          ],
        ];
        for (let i = 0; i < listings.length; i++) {
          const [name, category, pricePerDay, description] = listings[i];
          await Equipment.findOrCreate({
            where: { id: equipmentId(i + 1) },
            defaults: {
              vendorId: ids.vendors[i < 4 ? 0 : 1],
              name,
              category,
              pricePerDay,
              description,
              imageUrl: images[category],
              location: i < 4 ? "Karachi" : "Lahore",
              condition: i % 2 ? "Excellent" : "Good",
              available: true,
              rating: null,
            },
            transaction,
          });
        }
        const examples = [
          { e: 1, status: "Pending", start: 5, end: 7 },
          { e: 2, status: "Confirmed", start: 8, end: 9 },
          { e: 5, status: "Active", start: 0, end: 2 },
          { e: 6, status: "Completed", start: -7, end: -5 },
        ];
        for (let i = 0; i < examples.length; i++) {
          const b = examples[i],
            e = await Equipment.findByPk(equipmentId(b.e), { transaction });
          const startDate = offset(b.start),
            endDate = offset(b.end),
            durationDays = days(startDate, endDate);
          await Booking.findOrCreate({
            where: { id: bookingId(i + 1) },
            defaults: {
              customerId: ids.customer,
              customerEmail: "user@gmail.com",
              vendorId: e.vendorId,
              equipmentId: e.id,
              equipment: e.toJSON(),
              startDate,
              endDate,
              durationDays,
              pricePerDay: e.pricePerDay,
              totalAmount: durationDays * e.pricePerDay,
              status: b.status,
            },
            transaction,
          });
        }
        for (let i = 0; i < 2; i++)
          await Block.findOrCreate({
            where: { id: blockId(i + 1) },
            defaults: {
              equipmentId: equipmentId(i === 0 ? 3 : 7),
              startDate: offset(12),
              endDate: offset(14),
              reason: "Scheduled maintenance",
            },
            transaction,
          });
      });
    } finally {
      await db.close();
    }
  },
  async down(q) {
    if (process.env.NODE_ENV === "production")
      throw Error("Demo rollback is disabled in production");
    // Exact deterministic IDs only. RESTRICT intentionally aborts the transaction if real bookings now reference demo inventory.
    await q.sequelize.transaction(async (transaction) => {
      for (const [table, values] of [
        ["availability_blocks", [blockId(1), blockId(2)]],
        ["bookings", [1, 2, 3, 4].map(bookingId)],
        ["equipment", [1, 2, 3, 4, 5, 6, 7, 8].map(equipmentId)],
        ["accounts", [...ids.vendors, ids.customer]],
      ])
        await q.bulkDelete(table, { id: values }, { transaction });
    });
  },
};
