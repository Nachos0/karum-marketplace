using System;
using Microsoft.EntityFrameworkCore.Migrations;

#nullable disable

namespace Karum.Api.Migrations
{
    /// <inheritdoc />
    public partial class ExpandSupportTicketWorkflow : Migration
    {
        /// <inheritdoc />
        protected override void Up(MigrationBuilder migrationBuilder)
        {
            migrationBuilder.AddColumn<Guid>(
                name: "AssignedToAdminId",
                table: "SupportTickets",
                type: "uuid",
                nullable: true);

            migrationBuilder.AddColumn<Guid>(
                name: "OrderId",
                table: "SupportTickets",
                type: "uuid",
                nullable: true);

            migrationBuilder.AddColumn<string>(
                name: "OrderNumber",
                table: "SupportTickets",
                type: "text",
                nullable: true);

            migrationBuilder.AddColumn<int>(
                name: "Priority",
                table: "SupportTickets",
                type: "integer",
                nullable: false,
                defaultValue: 0);

            migrationBuilder.AddColumn<string>(
                name: "Source",
                table: "SupportTickets",
                type: "text",
                nullable: false,
                defaultValue: "");

            migrationBuilder.CreateIndex(
                name: "IX_SupportTickets_AssignedToAdminId",
                table: "SupportTickets",
                column: "AssignedToAdminId");

            migrationBuilder.CreateIndex(
                name: "IX_SupportTickets_OrderId",
                table: "SupportTickets",
                column: "OrderId");

            migrationBuilder.CreateIndex(
                name: "IX_SupportTickets_Status_AssignedToAdminId_UpdatedAt",
                table: "SupportTickets",
                columns: new[] { "Status", "AssignedToAdminId", "UpdatedAt" });

            migrationBuilder.AddForeignKey(
                name: "FK_SupportTickets_Orders_OrderId",
                table: "SupportTickets",
                column: "OrderId",
                principalTable: "Orders",
                principalColumn: "Id",
                onDelete: ReferentialAction.SetNull);

            migrationBuilder.AddForeignKey(
                name: "FK_SupportTickets_Users_AssignedToAdminId",
                table: "SupportTickets",
                column: "AssignedToAdminId",
                principalTable: "Users",
                principalColumn: "Id",
                onDelete: ReferentialAction.SetNull);
        }

        /// <inheritdoc />
        protected override void Down(MigrationBuilder migrationBuilder)
        {
            migrationBuilder.DropForeignKey(
                name: "FK_SupportTickets_Orders_OrderId",
                table: "SupportTickets");

            migrationBuilder.DropForeignKey(
                name: "FK_SupportTickets_Users_AssignedToAdminId",
                table: "SupportTickets");

            migrationBuilder.DropIndex(
                name: "IX_SupportTickets_AssignedToAdminId",
                table: "SupportTickets");

            migrationBuilder.DropIndex(
                name: "IX_SupportTickets_OrderId",
                table: "SupportTickets");

            migrationBuilder.DropIndex(
                name: "IX_SupportTickets_Status_AssignedToAdminId_UpdatedAt",
                table: "SupportTickets");

            migrationBuilder.DropColumn(
                name: "AssignedToAdminId",
                table: "SupportTickets");

            migrationBuilder.DropColumn(
                name: "OrderId",
                table: "SupportTickets");

            migrationBuilder.DropColumn(
                name: "OrderNumber",
                table: "SupportTickets");

            migrationBuilder.DropColumn(
                name: "Priority",
                table: "SupportTickets");

            migrationBuilder.DropColumn(
                name: "Source",
                table: "SupportTickets");
        }
    }
}
