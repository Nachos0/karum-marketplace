using Microsoft.EntityFrameworkCore.Migrations;

#nullable disable

namespace Karum.Api.Migrations
{
    /// <inheritdoc />
    public partial class AutoMigration_20260425 : Migration
    {
        /// <inheritdoc />
        protected override void Up(MigrationBuilder migrationBuilder)
        {
            migrationBuilder.AddColumn<decimal>(
                name: "CommissionRate",
                table: "SystemSettings",
                type: "numeric",
                nullable: false,
                defaultValue: 0m);

            migrationBuilder.AddColumn<bool>(
                name: "MaintenanceMode",
                table: "SystemSettings",
                type: "boolean",
                nullable: false,
                defaultValue: false);

            migrationBuilder.AddColumn<decimal>(
                name: "MinOrderIQD",
                table: "SystemSettings",
                type: "numeric",
                nullable: false,
                defaultValue: 0m);
        }

        /// <inheritdoc />
        protected override void Down(MigrationBuilder migrationBuilder)
        {
            migrationBuilder.DropColumn(
                name: "CommissionRate",
                table: "SystemSettings");

            migrationBuilder.DropColumn(
                name: "MaintenanceMode",
                table: "SystemSettings");

            migrationBuilder.DropColumn(
                name: "MinOrderIQD",
                table: "SystemSettings");
        }
    }
}
