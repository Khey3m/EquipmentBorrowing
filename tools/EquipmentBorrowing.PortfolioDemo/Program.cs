using EquipmentBorrowing.Application.Interfaces;
using EquipmentBorrowing.Domain;
using EquipmentBorrowing.Infrastructure.Persistence;
using Microsoft.EntityFrameworkCore;
using Npgsql;

// This initializer accepts only the isolated cluster started by the portfolio launcher.
try
{
    var connection = new NpgsqlConnectionStringBuilder(PostgresConfiguration.GetConnectionString());
    if (connection.Host != "127.0.0.1" || connection.Port != 55441 || connection.Database != "campuseq_portfolio_demo"
        || connection.Username != "portfolio_demo")
        throw new InvalidOperationException("Use tools/Start-PortfolioDemo.ps1 to initialize the isolated demo.");
    var database = connection.Database;
    connection.Database = "postgres";
    await using (var admin = new NpgsqlConnection(connection.ConnectionString))
    {
        await admin.OpenAsync();
        await using var exists = new NpgsqlCommand("SELECT EXISTS(SELECT 1 FROM pg_database WHERE datname = @name)", admin);
        exists.Parameters.AddWithValue("name", database);
        if (!(bool)(await exists.ExecuteScalarAsync())!)
        {
            await using var create = new NpgsqlCommand("CREATE DATABASE campuseq_portfolio_demo", admin);
            await create.ExecuteNonQueryAsync();
        }
    }
    connection.Database = database;
    await using var context = new EquipmentBorrowingDbContext(new DbContextOptionsBuilder<EquipmentBorrowingDbContext>()
        .UseNpgsql(connection.ConnectionString).Options);
    await context.Database.MigrateAsync();
    if (await context.Students.AnyAsync() || await context.Equipment.AnyAsync() || await context.Borrowings.AnyAsync())
    {
        Console.WriteLine("Existing portfolio records preserved. No reseed or reset performed.");
        return 0;
    }
    await using var transaction = await context.Database.BeginTransactionAsync();
    var ana = new Student(0, "DEMO-001", "Ana Rivera (fictional)");
    var ben = new Student(0, "DEMO-002", "Ben Santos (fictional)");
    var cam = new Student(0, "DEMO-003", "Cam Reyes (fictional)", isEligibleToBorrow: false);
    var camera = new Equipment(0, "DEMO-CAM", "DSLR Camera", "Fictional photography lab kit");
    var laptop = new Equipment(0, "DEMO-LAP", "Development Laptop", "Fictional laptop for project work");
    var projector = new Equipment(0, "DEMO-PRO", "Portable Projector", "Fictional presentation kit");
    var mic = new Equipment(0, "DEMO-MIC", "USB Microphone", "Fictional recording kit");
    context.Students.AddRange(ana, ben, cam);
    context.Equipment.AddRange(camera, laptop, projector, mic);
    await context.SaveChangesAsync();
    var today = new CampusClock().Today;
    var active = new Borrowing(ben.Id, laptop.Id, today.AddDays(-1), today.AddDays(2));
    laptop.MarkAsBorrowed();
    var returned = new Borrowing(ana.Id, mic.Id, today.AddDays(-5), today.AddDays(-2));
    returned.MarkAsReturned(today.AddDays(-3));
    context.Borrowings.AddRange(active, returned);
    await context.SaveChangesAsync();
    await transaction.CommitAsync();
    Console.WriteLine("Created fictional portfolio data: 3 students, 4 items, 1 active loan, 1 returned loan.");
    return 0;
}
catch (Exception error)
{
    Console.Error.WriteLine($"Portfolio initialization failed ({error.GetType().Name}). No connection details logged.");
    return 1;
}
