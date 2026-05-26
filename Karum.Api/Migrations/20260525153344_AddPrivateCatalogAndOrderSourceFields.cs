using Microsoft.EntityFrameworkCore.Migrations;

#nullable disable

namespace Karum.Api.Migrations
{
    /// <inheritdoc />
    public partial class AddPrivateCatalogAndOrderSourceFields : Migration
    {
        /// <inheritdoc />
        protected override void Up(MigrationBuilder migrationBuilder)
        {
            migrationBuilder.DropIndex(
                name: "IX_Orders_MerchantId",
                table: "Orders");

            migrationBuilder.AddColumn<int>(
                name: "CatalogMode",
                table: "Users",
                type: "integer",
                nullable: true);

            migrationBuilder.AddColumn<string>(
                name: "CatalogSlug",
                table: "Users",
                type: "text",
                nullable: true);

            migrationBuilder.AddColumn<bool>(
                name: "IsCatalogActive",
                table: "Users",
                type: "boolean",
                nullable: true);

            migrationBuilder.AddColumn<string>(
                name: "GuestArea",
                table: "Orders",
                type: "text",
                nullable: false,
                defaultValue: "");

            migrationBuilder.AddColumn<string>(
                name: "GuestRetailerName",
                table: "Orders",
                type: "text",
                nullable: false,
                defaultValue: "");

            migrationBuilder.AddColumn<string>(
                name: "GuestRetailerPhone",
                table: "Orders",
                type: "text",
                nullable: false,
                defaultValue: "");

            migrationBuilder.AddColumn<string>(
                name: "GuestShopName",
                table: "Orders",
                type: "text",
                nullable: false,
                defaultValue: "");

            migrationBuilder.AddColumn<int>(
                name: "Source",
                table: "Orders",
                type: "integer",
                nullable: false,
                defaultValue: 0);

            migrationBuilder.CreateIndex(
                name: "IX_Users_CatalogSlug",
                table: "Users",
                column: "CatalogSlug",
                unique: true,
                filter: "\"CatalogSlug\" <> ''");

            migrationBuilder.CreateIndex(
                name: "IX_Orders_MerchantId_Source_CreatedAt",
                table: "Orders",
                columns: new[] { "MerchantId", "Source", "CreatedAt" });

            migrationBuilder.CreateIndex(
                name: "IX_Orders_OrderNumber",
                table: "Orders",
                column: "OrderNumber",
                unique: true,
                filter: "\"OrderNumber\" <> ''");
        }

        /// <inheritdoc />
        protected override void Down(MigrationBuilder migrationBuilder)
        {
            migrationBuilder.DropIndex(
                name: "IX_Users_CatalogSlug",
                table: "Users");

            migrationBuilder.DropIndex(
                name: "IX_Orders_MerchantId_Source_CreatedAt",
                table: "Orders");

            migrationBuilder.DropIndex(
                name: "IX_Orders_OrderNumber",
                table: "Orders");

            migrationBuilder.DropColumn(
                name: "CatalogMode",
                table: "Users");

            migrationBuilder.DropColumn(
                name: "CatalogSlug",
                table: "Users");

            migrationBuilder.DropColumn(
                name: "IsCatalogActive",
                table: "Users");

            migrationBuilder.DropColumn(
                name: "GuestArea",
                table: "Orders");

            migrationBuilder.DropColumn(
                name: "GuestRetailerName",
                table: "Orders");

            migrationBuilder.DropColumn(
                name: "GuestRetailerPhone",
                table: "Orders");

            migrationBuilder.DropColumn(
                name: "GuestShopName",
                table: "Orders");

            migrationBuilder.DropColumn(
                name: "Source",
                table: "Orders");

            migrationBuilder.CreateIndex(
                name: "IX_Orders_MerchantId",
                table: "Orders",
                column: "MerchantId");
        }
    }
}
