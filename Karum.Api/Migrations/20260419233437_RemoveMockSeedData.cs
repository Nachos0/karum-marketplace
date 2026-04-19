using System;
using Microsoft.EntityFrameworkCore.Migrations;

#nullable disable

#pragma warning disable CA1814 // Prefer jagged arrays over multidimensional

namespace Karum.Api.Migrations
{
    /// <inheritdoc />
    public partial class RemoveMockSeedData : Migration
    {
        /// <inheritdoc />
        protected override void Up(MigrationBuilder migrationBuilder)
        {
            migrationBuilder.DeleteData(
                table: "Products",
                keyColumn: "Id",
                keyValue: new Guid("00000000-0000-0000-0000-000000000101"));

            migrationBuilder.DeleteData(
                table: "Products",
                keyColumn: "Id",
                keyValue: new Guid("00000000-0000-0000-0000-000000000102"));

            migrationBuilder.DeleteData(
                table: "Products",
                keyColumn: "Id",
                keyValue: new Guid("00000000-0000-0000-0000-000000000103"));

            migrationBuilder.DeleteData(
                table: "Products",
                keyColumn: "Id",
                keyValue: new Guid("00000000-0000-0000-0000-000000000201"));

            migrationBuilder.DeleteData(
                table: "Products",
                keyColumn: "Id",
                keyValue: new Guid("00000000-0000-0000-0000-000000000202"));

            migrationBuilder.DeleteData(
                table: "Products",
                keyColumn: "Id",
                keyValue: new Guid("00000000-0000-0000-0000-000000000203"));

            migrationBuilder.DeleteData(
                table: "Users",
                keyColumn: "Id",
                keyValue: new Guid("00000000-0000-0000-0000-000000000003"));

            migrationBuilder.DeleteData(
                table: "Users",
                keyColumn: "Id",
                keyValue: new Guid("00000000-0000-0000-0000-000000000001"));

            migrationBuilder.DeleteData(
                table: "Users",
                keyColumn: "Id",
                keyValue: new Guid("00000000-0000-0000-0000-000000000002"));
        }

        /// <inheritdoc />
        protected override void Down(MigrationBuilder migrationBuilder)
        {
            migrationBuilder.InsertData(
                table: "Users",
                columns: new[] { "Id", "BannerUrl", "BusinessName", "CreatedAt", "Email", "FullName", "IsActive", "LogoUrl", "MinimumOrderValueIQD", "PasswordHash", "Merchant_PhoneNumber", "PhotoUrl", "Role" },
                values: new object[,]
                {
                    { new Guid("00000000-0000-0000-0000-000000000001"), "", "شركة الأغذية الوطنية", new DateTime(2025, 1, 1, 0, 0, 0, 0, DateTimeKind.Utc), "merchant1@karum.iq", "", true, "", 50000m, "hash", "", "", 1 },
                    { new Guid("00000000-0000-0000-0000-000000000002"), "", "مخازن المنظفات الكبرى", new DateTime(2025, 1, 1, 0, 0, 0, 0, DateTimeKind.Utc), "merchant2@karum.iq", "", true, "", 50000m, "hash", "", "", 1 }
                });

            migrationBuilder.InsertData(
                table: "Users",
                columns: new[] { "Id", "Address", "CreatedAt", "Email", "FullName", "IsVerified", "PasswordHash", "PhoneNumber", "PhotoUrl", "Role", "StoreName" },
                values: new object[] { new Guid("00000000-0000-0000-0000-000000000003"), "", new DateTime(2025, 1, 1, 0, 0, 0, 0, DateTimeKind.Utc), "retailer1@karum.iq", "", true, "hash", "", "", 2, "أسواق مصطفى" });

            migrationBuilder.InsertData(
                table: "Products",
                columns: new[] { "Id", "BasePriceUSD", "Category", "Description", "ImageUrl", "IsActive", "MerchantId", "Name", "StockQuantity" },
                values: new object[,]
                {
                    { new Guid("00000000-0000-0000-0000-000000000101"), 16.80m, "عام", "", "", true, new Guid("00000000-0000-0000-0000-000000000001"), "أرز السفير 50 كغم", 100 },
                    { new Guid("00000000-0000-0000-0000-000000000102"), 22.50m, "عام", "", "", true, new Guid("00000000-0000-0000-0000-000000000001"), "زيت التونسا كارتون", 100 },
                    { new Guid("00000000-0000-0000-0000-000000000103"), 8.00m, "عام", "", "", true, new Guid("00000000-0000-0000-0000-000000000001"), "سكر الأسرة 10 كغم", 100 },
                    { new Guid("00000000-0000-0000-0000-000000000201"), 12.00m, "عام", "", "", true, new Guid("00000000-0000-0000-0000-000000000002"), "مسحوق غسيل بونكس", 100 },
                    { new Guid("00000000-0000-0000-0000-000000000202"), 5.50m, "عام", "", "", true, new Guid("00000000-0000-0000-0000-000000000002"), "قاصر زاهي", 100 },
                    { new Guid("00000000-0000-0000-0000-000000000203"), 19.99m, "عام", "", "", true, new Guid("00000000-0000-0000-0000-000000000002"), "شامبو بانتين درزن", 100 }
                });
        }
    }
}
