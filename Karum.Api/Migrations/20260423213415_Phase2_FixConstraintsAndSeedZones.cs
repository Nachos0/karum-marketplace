using System;
using Microsoft.EntityFrameworkCore.Migrations;
using Npgsql.EntityFrameworkCore.PostgreSQL.Metadata;

#nullable disable

namespace Karum.Api.Migrations
{
    /// <inheritdoc />
    public partial class Phase2_FixConstraintsAndSeedZones : Migration
    {
        /// <inheritdoc />
        protected override void Up(MigrationBuilder migrationBuilder)
        {
            migrationBuilder.DropForeignKey(
                name: "FK_ExchangeRates_Users_SetByAdminId",
                table: "ExchangeRates");

            migrationBuilder.DropIndex(
                name: "IX_Favorites_RetailerId",
                table: "Favorites");

            migrationBuilder.AlterColumn<decimal>(
                name: "AvailableCreditIQD",
                table: "RetailerCredits",
                type: "numeric(18,2)",
                nullable: false,
                oldClrType: typeof(decimal),
                oldType: "numeric");

            migrationBuilder.AlterColumn<Guid>(
                name: "SetByAdminId",
                table: "ExchangeRates",
                type: "uuid",
                nullable: true,
                oldClrType: typeof(Guid),
                oldType: "uuid");

            migrationBuilder.CreateTable(
                name: "RetailerProductHistories",
                columns: table => new
                {
                    Id = table.Column<int>(type: "integer", nullable: false)
                        .Annotation("Npgsql:ValueGenerationStrategy", NpgsqlValueGenerationStrategy.IdentityByDefaultColumn),
                    RetailerId = table.Column<Guid>(type: "uuid", nullable: false),
                    ProductId = table.Column<Guid>(type: "uuid", nullable: false),
                    LastOrderedDate = table.Column<DateTime>(type: "timestamp with time zone", nullable: false),
                    AverageOrderIntervalDays = table.Column<decimal>(type: "numeric(18,2)", nullable: false),
                    AverageQuantity = table.Column<decimal>(type: "numeric(18,2)", nullable: false),
                    TotalOrderCount = table.Column<int>(type: "integer", nullable: false)
                },
                constraints: table =>
                {
                    table.PrimaryKey("PK_RetailerProductHistories", x => x.Id);
                    table.ForeignKey(
                        name: "FK_RetailerProductHistories_Products_ProductId",
                        column: x => x.ProductId,
                        principalTable: "Products",
                        principalColumn: "Id",
                        onDelete: ReferentialAction.Restrict);
                    table.ForeignKey(
                        name: "FK_RetailerProductHistories_Users_RetailerId",
                        column: x => x.RetailerId,
                        principalTable: "Users",
                        principalColumn: "Id",
                        onDelete: ReferentialAction.Restrict);
                });

            migrationBuilder.CreateIndex(
                name: "IX_Favorites_RetailerId_ProductId",
                table: "Favorites",
                columns: new[] { "RetailerId", "ProductId" },
                unique: true);

            migrationBuilder.CreateIndex(
                name: "IX_RetailerProductHistories_ProductId",
                table: "RetailerProductHistories",
                column: "ProductId");

            migrationBuilder.CreateIndex(
                name: "IX_RetailerProductHistories_RetailerId_ProductId",
                table: "RetailerProductHistories",
                columns: new[] { "RetailerId", "ProductId" },
                unique: true);

            migrationBuilder.AddForeignKey(
                name: "FK_ExchangeRates_Users_SetByAdminId",
                table: "ExchangeRates",
                column: "SetByAdminId",
                principalTable: "Users",
                principalColumn: "Id",
                onDelete: ReferentialAction.SetNull);

            // Seed the 8 Basra delivery zones (idempotent — only inserts if table is empty)
            migrationBuilder.Sql(@"
                INSERT INTO ""DeliveryZones"" (""CityName"", ""NeighborhoodName"", ""IsActive"")
                SELECT * FROM (VALUES
                    ('Basra', 'العشار', true),
                    ('Basra', 'الجزائر', true),
                    ('Basra', 'أبو الخصيب', true),
                    ('Basra', 'الزبير', true),
                    ('Basra', 'المعقل', true),
                    ('Basra', 'القبلة', true),
                    ('Basra', 'الحيانية', true),
                    ('Basra', 'الشط', true)
                ) AS v(city, neighborhood, active)
                WHERE NOT EXISTS (SELECT 1 FROM ""DeliveryZones"" LIMIT 1);
            ");
        }

        /// <inheritdoc />
        protected override void Down(MigrationBuilder migrationBuilder)
        {
            migrationBuilder.DropForeignKey(
                name: "FK_ExchangeRates_Users_SetByAdminId",
                table: "ExchangeRates");

            migrationBuilder.DropTable(
                name: "RetailerProductHistories");

            migrationBuilder.DropIndex(
                name: "IX_Favorites_RetailerId_ProductId",
                table: "Favorites");

            migrationBuilder.AlterColumn<decimal>(
                name: "AvailableCreditIQD",
                table: "RetailerCredits",
                type: "numeric",
                nullable: false,
                oldClrType: typeof(decimal),
                oldType: "numeric(18,2)");

            migrationBuilder.AlterColumn<Guid>(
                name: "SetByAdminId",
                table: "ExchangeRates",
                type: "uuid",
                nullable: false,
                defaultValue: new Guid("00000000-0000-0000-0000-000000000000"),
                oldClrType: typeof(Guid),
                oldType: "uuid",
                oldNullable: true);

            migrationBuilder.CreateIndex(
                name: "IX_Favorites_RetailerId",
                table: "Favorites",
                column: "RetailerId");

            migrationBuilder.AddForeignKey(
                name: "FK_ExchangeRates_Users_SetByAdminId",
                table: "ExchangeRates",
                column: "SetByAdminId",
                principalTable: "Users",
                principalColumn: "Id",
                onDelete: ReferentialAction.Cascade);
        }
    }
}
